"""Built-in `archive` plugin: chronological Time Index (/archive/) + auto-configured RSS/Atom/Sitemap/robots."""

from __future__ import annotations

import html as html_lib
from collections import defaultdict
from datetime import datetime, timezone
from email.utils import format_datetime
from typing import Any

from cianel.config import resolve_base_path
from cianel.engine.scanner import matches_any
from cianel.models import ContentTypeSpec, PageRecord, VirtualPage
from cianel.plugins.protocol import CianelPlugin, SiteContext
from cianel.text import build_absolute_url
from cianel.theme.renderer import _prefix_body_urls


def _date_str(page: PageRecord) -> str:
    return str(page.meta.get("date") or "")


def _year_of(date_s: str) -> str:
    return date_s[:4] if len(date_s) >= 4 and date_s[:4].isdigit() else "Undated"


def _month_day_of(date_s: str) -> str:
    return date_s[5:10] if len(date_s) >= 10 else (date_s or "—")


def _parse_dt(date_s: str) -> datetime | None:
    if len(date_s) >= 10:
        try:
            return datetime.strptime(date_s[:10], "%Y-%m-%d").replace(tzinfo=timezone.utc)
        except ValueError:
            return None
    return None


def _cdata(text: str) -> str:
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"


def _validate_feed_path(value: Any, default: str, key: str) -> str:
    raw = str(value or default).replace("\\", "/").strip("/") or default
    if ".." in raw.split("/"):
        raise ValueError(f"Invalid {key} '{raw}': path must not contain '..' segments.")
    return raw


class ArchivePlugin(CianelPlugin):
    name = "archive"
    priority = 50

    def generate_pages(self, ctx: SiteContext) -> list[VirtualPage]:
        site_cfg = ctx.config.get("site", {})
        feeds_cfg = ctx.config.get("feeds", {})
        base_url = str(site_cfg.get("url", "https://example.com")).rstrip("/")
        base_path = resolve_base_path(ctx.config, is_dev=ctx.is_dev)
        home_url = build_absolute_url(base_url, "/", base_path)
        site_title = str(site_cfg.get("title", "cianel"))
        site_desc = str(site_cfg.get("description", ""))
        site_lang = str(site_cfg.get("lang", "en"))
        site_author = str(site_cfg.get("author", ""))

        feeds_enabled = bool(feeds_cfg.get("enabled", True))
        emit_rss = feeds_enabled and bool(feeds_cfg.get("rss", True))
        emit_atom = feeds_enabled and bool(feeds_cfg.get("atom", True))
        emit_sitemap = feeds_enabled and bool(feeds_cfg.get("sitemap", True))
        emit_robots = feeds_enabled and bool(feeds_cfg.get("robots", True))
        rss_path = _validate_feed_path(feeds_cfg.get("rss_path", "rss.xml"), "rss.xml", "feeds.rss_path")
        atom_path = _validate_feed_path(feeds_cfg.get("atom_path", "atom.xml"), "atom.xml", "feeds.atom_path")
        feed_limit = int(feeds_cfg.get("limit", self.config.get("feed_limit", 30)))
        full_content = bool(feeds_cfg.get("full_content", False))
        include_types = {str(t) for t in (feeds_cfg.get("include_types") or []) if str(t).strip()}
        exclude_tags = {str(t).lower() for t in (feeds_cfg.get("exclude_tags") or []) if str(t).strip()}
        exclude_paths = [str(p).strip().replace("\\", "/") for p in (feeds_cfg.get("exclude_paths") or []) if str(p).strip()]

        indexable: list[PageRecord] = []
        feedable: list[PageRecord] = []
        for p in ctx.pages:
            if p.extra.get("unlisted") or p.route == "/":
                continue
            ct = ctx.content_types.get(p.content_type) or ContentTypeSpec(name=p.content_type)
            if ct.index_in_archive:
                indexable.append(p)
            if not ct.index_in_feeds:
                continue
            if include_types and p.content_type not in include_types:
                continue
            if exclude_tags and any(str(t).lower() in exclude_tags for t in (p.meta.get("tags") or [])):
                continue
            if exclude_paths and matches_any(p.rel_source, exclude_paths):
                continue
            feedable.append(p)

        indexable.sort(key=lambda p: (_date_str(p), p.route), reverse=True)
        feedable.sort(key=lambda p: (_date_str(p), p.route), reverse=True)

        grouped: dict[str, list[dict[str, Any]]] = defaultdict(list)
        for p in indexable:
            ds = _date_str(p)
            grouped[_year_of(ds)].append(
                {
                    "title": p.meta.get("title") or p.source.stem,
                    "route": p.route,
                    "date": ds,
                    "md": _month_day_of(ds),
                    "tags": [str(t) for t in (p.meta.get("tags") or [])],
                    "type": p.content_type,
                }
            )

        years = sorted(
            grouped.keys(),
            key=lambda y: (0 if y.isdigit() else 1, -(int(y) if y.isdigit() else 0)),
        )
        year_groups = [{"year": y, "items": grouped[y]} for y in years]

        out: list[VirtualPage] = [
            VirtualPage(
                route="/archive/",
                template="archive.html",
                context={
                    "title": "Archive",
                    "year_groups": year_groups,
                    "total_count": len(indexable),
                },
            )
        ]

        now_dt = datetime.now(timezone.utc)
        now_rfc = format_datetime(now_dt, usegmt=False)
        now_iso = now_dt.strftime("%Y-%m-%dT%H:%M:%SZ")
        feed_slice = feedable[:feed_limit] if feed_limit > 0 else feedable

        if emit_rss:
            ns_content = ' xmlns:content="http://purl.org/rss/1.0/modules/content/"' if full_content else ""
            rss_items = []
            for p in feed_slice:
                title = html_lib.escape(str(p.meta.get("title") or p.source.stem))
                link = build_absolute_url(base_url, p.route, base_path)
                raw_desc = str(p.meta.get("summary") or p.meta.get("tldr") or p.extra.get("plain_excerpt") or "")
                desc = html_lib.escape(raw_desc)
                dt = _parse_dt(_date_str(p))
                pub_xml = f"      <pubDate>{format_datetime(dt, usegmt=False)}</pubDate>\n" if dt else ""
                cats_xml = "".join(
                    f"      <category>{html_lib.escape(str(t))}</category>\n"
                    for t in (p.meta.get("tags") or [])
                )
                content_xml = (
                    f"      <content:encoded>{_cdata(_prefix_body_urls(p.body_html, base_path))}</content:encoded>\n"
                    if full_content and p.body_html
                    else ""
                )
                rss_items.append(
                    f"    <item>\n"
                    f"      <title>{title}</title>\n"
                    f"      <link>{html_lib.escape(link)}</link>\n"
                    f'      <guid isPermaLink="true">{html_lib.escape(link)}</guid>\n'
                    f"{pub_xml}"
                    f"{cats_xml}"
                    f"      <description>{desc}</description>\n"
                    f"{content_xml}"
                    f"    </item>"
                )
            rss_self = html_lib.escape(build_absolute_url(base_url, f"/{rss_path}", base_path))
            rss_xml = (
                '<?xml version="1.0" encoding="UTF-8"?>\n'
                f'<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom"{ns_content}>\n'
                "  <channel>\n"
                f"    <title>{html_lib.escape(site_title)}</title>\n"
                f"    <link>{html_lib.escape(home_url)}</link>\n"
                f"    <description>{html_lib.escape(site_desc)}</description>\n"
                f"    <language>{html_lib.escape(site_lang)}</language>\n"
                f'    <atom:link href="{rss_self}" rel="self" type="application/rss+xml"/>\n'
                f"    <lastBuildDate>{now_rfc}</lastBuildDate>\n"
                + "\n".join(rss_items)
                + "\n  </channel>\n</rss>\n"
            )
            out.append(VirtualPage(route=f"/{rss_path}", output_rel=rss_path, raw_content=rss_xml))

        if emit_atom:
            atom_entries = []
            for p in feed_slice:
                title = html_lib.escape(str(p.meta.get("title") or p.source.stem))
                link = build_absolute_url(base_url, p.route, base_path)
                ds = _date_str(p)
                updated = f"{ds[:10]}T00:00:00Z" if _parse_dt(ds) else now_iso
                raw_summary = str(p.meta.get("summary") or p.meta.get("tldr") or p.extra.get("plain_excerpt") or "")
                cats_xml = "".join(
                    f'    <category term="{html_lib.escape(str(t))}"/>\n'
                    for t in (p.meta.get("tags") or [])
                )
                content_xml = (
                    f'    <content type="html">{html_lib.escape(_prefix_body_urls(p.body_html, base_path))}</content>\n'
                    if full_content and p.body_html
                    else ""
                )
                atom_entries.append(
                    f"  <entry>\n"
                    f"    <title>{title}</title>\n"
                    f'    <link href="{html_lib.escape(link)}"/>\n'
                    f"    <id>{html_lib.escape(link)}</id>\n"
                    f"    <updated>{updated}</updated>\n"
                    f"{cats_xml}"
                    f"    <summary>{html_lib.escape(raw_summary)}</summary>\n"
                    f"{content_xml}"
                    f"  </entry>"
                )
            atom_self = html_lib.escape(build_absolute_url(base_url, f"/{atom_path}", base_path))
            author_block = f"  <author><name>{html_lib.escape(site_author)}</name></author>\n" if site_author else ""
            atom_xml = (
                '<?xml version="1.0" encoding="UTF-8"?>\n'
                '<feed xmlns="http://www.w3.org/2005/Atom">\n'
                f"  <title>{html_lib.escape(site_title)}</title>\n"
                f'  <link href="{html_lib.escape(home_url)}"/>\n'
                f'  <link href="{atom_self}" rel="self" type="application/atom+xml"/>\n'
                f"  <id>{html_lib.escape(home_url)}</id>\n"
                f"  <updated>{now_iso}</updated>\n"
                f"{author_block}"
                + "\n".join(atom_entries)
                + "\n</feed>\n"
            )
            out.append(VirtualPage(route=f"/{atom_path}", output_rel=atom_path, raw_content=atom_xml))

        if emit_sitemap:
            urls = [
                home_url,
                build_absolute_url(base_url, "/archive/", base_path),
                build_absolute_url(base_url, "/tags/", base_path),
            ]
            urls.extend(build_absolute_url(base_url, p.route, base_path) for p in indexable)
            sitemap_body = "\n".join(f"  <url><loc>{html_lib.escape(u)}</loc></url>" for u in urls)
            sitemap_xml = (
                '<?xml version="1.0" encoding="UTF-8"?>\n'
                '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
                f"{sitemap_body}\n"
                "</urlset>\n"
            )
            out.append(VirtualPage(route="/sitemap.xml", output_rel="sitemap.xml", raw_content=sitemap_xml))

        if emit_robots:
            robots_lines = ["User-agent: *", "Allow: /"]
            if emit_sitemap:
                robots_lines.append(f"Sitemap: {build_absolute_url(base_url, '/sitemap.xml', base_path)}")
            out.append(VirtualPage(route="/robots.txt", output_rel="robots.txt", raw_content="\n".join(robots_lines) + "\n"))

        return out


def create_plugin(config: dict[str, Any]) -> CianelPlugin:
    return ArchivePlugin()
