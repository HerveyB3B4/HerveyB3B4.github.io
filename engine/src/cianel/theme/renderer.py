"""HTML rendering with CSS-first override support, license resolution, and SSE live reload."""

from __future__ import annotations

import html as html_lib
import re
import shutil
from datetime import datetime
from pathlib import Path
from typing import Any

from jinja2 import TemplateNotFound

from cianel.config import resolve_base_path
from cianel.models import PageRecord, VirtualPage
from cianel.text import build_absolute_url, tag_to_slug
from cianel.theme.loader import ThemeBundle, load_theme, prefix_url

_DEV_SSE_SCRIPT = """<script>
(() => {
  const es = new EventSource("/__cianel_events");
  es.onmessage = (ev) => {
    if (ev.data === "css") {
      document.querySelectorAll('link[rel="stylesheet"]').forEach((l) => {
        const href = l.getAttribute("href");
        if (href && href.startsWith("/")) {
          const base = href.split("?")[0];
          l.setAttribute("href", base + "?t=" + Date.now());
        }
      });
    } else if (ev.data === "reload") {
      location.reload();
    }
  };
})();
</script>"""


_COLOR_VAR_MAP = {
    "bg": "--color-global-bg",
    "text": "--color-global-text",
    "muted": "--color-muted",
    "link": "--color-link",
    "accent": "--color-accent",
    "accent_2": "--color-accent-2",
    "quote": "--color-quote",
}

_LAYOUT_VAR_MAP = {
    "content_max_width": "--content-max-width",
    "document_max_width": "--document-max-width",
    "document_wide_max_width": "--document-wide-max-width",
    "margin_width": "--margin-width",
    "margin_gap": "--margin-gap",
    "prose_line_height": "--prose-line-height",
    "stage_width": "--stage-w",
    "rail_width": "--rail-w",
    "rail_gap": "--rail-gap",
}

_FONT_VAR_MAP = {
    "ui": "--font-ui",
    "prose": "--font-prose",
    "mono": "--font-mono",
    "sans": "--font-sans",
    "serif": "--font-serif",
    "math": "--font-math",
}


_ROOT_ATTR_URL_RE = re.compile(r'(\b(?:href|src)=")(/[^"#?]*[^"]*)"', re.IGNORECASE)
_STYLE_UNSAFE_RE = re.compile(r"[;<>{}\r\n]")
_STYLE_URL_RE = re.compile(r"(?i)url\s*\(")


def _safe_css_val(value: Any) -> str:
    # Strip CSS/HTML delimiters, newlines, and url( calls so site.toml overrides cannot break out.
    cleaned = _STYLE_UNSAFE_RE.sub("", str(value))
    return _STYLE_URL_RE.sub("", cleaned).strip()


def _prefix_body_urls(body_html: str, base_path: str) -> str:
    # Normalize root-relative href/src attributes (subpath prefixing + RFC-3986 path encoding).
    return _ROOT_ATTR_URL_RE.sub(
        lambda m: f'{m.group(1)}{prefix_url(m.group(2), base_path)}"',
        body_html,
    )


def _build_config_theme_css(config: dict[str, Any]) -> str:
    """Generate minimal CSS variable overrides declared directly in site.toml [theme.*]."""
    theme_cfg = config.get("theme", {})
    root_decls: list[str] = []
    dark_decls: list[str] = []

    colors = theme_cfg.get("colors", {})
    if isinstance(colors, dict):
        light = colors.get("light", {})
        if isinstance(light, dict):
            for k, css_var in _COLOR_VAR_MAP.items():
                if light.get(k):
                    root_decls.append(f"{css_var}:{_safe_css_val(light[k])}")
        dark = colors.get("dark", {})
        if isinstance(dark, dict):
            for k, css_var in _COLOR_VAR_MAP.items():
                if dark.get(k):
                    dark_decls.append(f"{css_var}:{_safe_css_val(dark[k])}")

    layout = theme_cfg.get("layout", {})
    if isinstance(layout, dict):
        for k, css_var in _LAYOUT_VAR_MAP.items():
            if layout.get(k) not in (None, ""):
                root_decls.append(f"{css_var}:{_safe_css_val(layout[k])}")

    fonts = theme_cfg.get("fonts", {})
    if isinstance(fonts, dict):
        for k, css_var in _FONT_VAR_MAP.items():
            if fonts.get(k):
                root_decls.append(f"{css_var}:{_safe_css_val(fonts[k])}")

    blocks: list[str] = []
    if root_decls:
        blocks.append(":root{" + ";".join(root_decls) + "}")
    if dark_decls:
        blocks.append('html[data-theme="dark"]{' + ";".join(dark_decls) + "}")
    return "".join(blocks)


def resolve_license(
    config: dict[str, Any],
    meta: dict[str, Any],
    route: str,
    base_path: str | None = None,
) -> dict[str, Any] | None:
    """Resolve effective copyright/license metadata for a page (supporting per-page override/opt-out)."""
    global_lic = config.get("license", {})
    page_lic = meta.get("license")
    if page_lic is False:
        return None
    if not global_lic.get("enabled", True) and not page_lic:
        return None

    name = str(global_lic.get("name", "CC BY-NC-SA 4.0"))
    url = str(global_lic.get("url", ""))
    author = str(global_lic.get("author") or config.get("site", {}).get("author") or "")
    notice_tpl = str(global_lic.get("notice", "Unless otherwise noted, this work is licensed under {license}. Attribution required."))
    show_permalink = bool(global_lic.get("show_permalink", True))

    if isinstance(page_lic, str) and page_lic.strip():
        name = page_lic.strip()
        url = ""
    elif isinstance(page_lic, dict):
        name = str(page_lic.get("name", name))
        url = str(page_lic.get("url", url))
        author = str(page_lic.get("author", author))
        if "notice" in page_lic:
            notice_tpl = str(page_lic["notice"])

    eff_base_path = resolve_base_path(config) if base_path is None else base_path
    base_url = str(config.get("site", {}).get("url", "")).rstrip("/")
    permalink = build_absolute_url(base_url, route, eff_base_path)
    date_s = str(meta.get("date") or "")
    updated_s = str(meta.get("updated") or "")
    notice_parts = notice_tpl.split("{license}")

    return {
        "name": name,
        "url": url,
        "author": author,
        "date": date_s,
        "updated": updated_s,
        "permalink": permalink,
        "show_permalink": show_permalink,
        "notice_before": notice_parts[0],
        "notice_after": notice_parts[1] if len(notice_parts) > 1 else "",
    }


class ThemeRenderer:
    """Renders PageRecord and VirtualPage objects via Jinja2 + cactus CSS-first tokens."""

    def __init__(
        self,
        root: Path,
        config: dict[str, Any],
        is_dev: bool = False,
        theme_bundle: ThemeBundle | None = None,
        tag_routes: dict[str, str] | None = None,
    ) -> None:
        self.root = root
        self.config = config
        self.is_dev = is_dev
        self.base_path = resolve_base_path(config, is_dev=is_dev)
        self.tag_routes = tag_routes
        base_path = self.base_path

        def _tag_href(tag: str) -> str | None:
            if tag_routes is not None:
                route = tag_routes.get(tag)
                return prefix_url(route, base_path) if route else None
            return prefix_url(f"/tags/{tag_to_slug(tag)}/", base_path)

        self.theme_bundle = theme_bundle or load_theme(
            root, config, base_path=self.base_path, auto_reload=is_dev
        )
        self.env = self.theme_bundle.env
        self.theme_dirs = self.theme_bundle.dirs
        self.theme_dir = self.theme_dirs[0]
        self.theme_cfg = config.get("theme", {})
        self.override_css_rel = str(self.theme_cfg.get("override_css", "themes/override/override.css"))
        self.has_override_css = (self.root / self.override_css_rel).is_file()
        self.config_theme_css = _build_config_theme_css(config)
        self.current_year = datetime.now().year
        self._tpl_cache: dict[str, Any] = {}
        # Precompute site-wide template context once per render pass instead of rebuilding per page.
        self._static_ctx: dict[str, Any] = {
            "site": self.config.get("site", {}),
            "base_path": self.base_path,
            "tag_href": _tag_href,
            "profile": self.config.get("profile", {}),
            "home_cfg": self.config.get("home", {}),
            "footer_cfg": self.config.get("footer", {}),
            "feeds": self.config.get("feeds", {}),
            "theme": self.theme_cfg,
            "theme_styles": self.theme_bundle.styles,
            "theme_scripts": self.theme_bundle.scripts,
            "fonts": self.theme_cfg.get("fonts", {}),
            "config_theme_css": self.config_theme_css,
            "nav": self.config.get("nav", []),
            "license_cfg": self.config.get("license", {}),
            "has_override_css": self.has_override_css,
            "search_enabled": bool(self.config.get("plugins", {}).get("search", {}).get("enabled", True)),
            "year": self.current_year,
            "is_dev": self.is_dev,
        }

    @staticmethod
    def _copy_if_newer(src: Path, dst: Path) -> None:
        # Skip redundant asset writes when destination size matches and mtime is at least as new.
        if dst.is_file():
            s_st, d_st = src.stat(), dst.stat()
            if s_st.st_size == d_st.st_size and d_st.st_mtime_ns >= s_st.st_mtime_ns:
                return
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)

    def copy_assets(self, out_dir: Path) -> list[str]:
        written: list[str] = []
        assets_dst = out_dir / "assets"
        winners: dict[Path, Path] = {}
        # Resolve winning source per relative key child-first so child assets never lose to parent mtime/size.
        for tdir in self.theme_bundle.dirs:
            assets_src = tdir / "assets"
            if assets_src.is_dir():
                for p in assets_src.rglob("*"):
                    if p.is_file():
                        rel = p.relative_to(assets_src)
                        if rel not in winners:
                            winners[rel] = p

        if winners:
            assets_dst.mkdir(parents=True, exist_ok=True)
        for rel, src in winners.items():
            self._copy_if_newer(src, assets_dst / rel)
            written.append(f"assets/{rel.as_posix()}")

        if self.has_override_css:
            self._copy_if_newer(self.root / self.override_css_rel, assets_dst / "override.css")
            written.append("assets/override.css")
        return sorted(set(written))

    def _base_context(self, slots: dict[str, list[str]] | None = None) -> dict[str, Any]:
        slot_map = dict(slots or {})
        if self.is_dev:
            slot_map.setdefault("body_end", []).append(_DEV_SSE_SCRIPT)
        ctx = self._static_ctx.copy()
        ctx["slots"] = slot_map
        return ctx

    def _get_template(self, name: str):
        cached = self._tpl_cache.get(name)
        if cached is not None:
            return cached
        try:
            tpl = self.env.get_template(name)
        except TemplateNotFound:
            tpl = self.env.get_template("doc.html")
        self._tpl_cache[name] = tpl
        return tpl

    def _canonical_url(self, route: str) -> str:
        base_url = str(self.config.get("site", {}).get("url") or "").rstrip("/")
        return build_absolute_url(base_url, route, self.base_path)

    def render_page(self, page: PageRecord, template: str, slots: dict[str, list[str]] | None = None) -> str:
        body_html = _prefix_body_urls(page.body_html, self.base_path)
        title_str = str(page.meta.get("title") or page.source.stem)
        if template == "raw.html" or page.meta.get("layout") == "raw":
            safe_lang = html_lib.escape(str(self.config["site"].get("lang", "en")), quote=True)
            safe_title = html_lib.escape(title_str, quote=True)
            return f'<!DOCTYPE html><html lang="{safe_lang}"><head><meta charset="utf-8"><title>{safe_title}</title></head><body>{body_html}</body></html>'
        tpl = self._get_template(template)
        ctx = self._base_context(slots)
        ctx.update(
            {
                "page": page,
                "body_html": body_html,
                "meta": page.meta,
                "title": title_str,
                "description": page.meta.get("summary") or page.meta.get("tldr") or self.config["site"].get("description", ""),
                "prose_font": page.meta.get("prose_font") or self.theme_cfg.get("prose_font", "sans"),
                "active_route": page.route,
                "page_url": self._canonical_url(page.route),
                "page_license": resolve_license(self.config, page.meta, page.route, base_path=self.base_path),
            }
        )
        return tpl.render(**ctx)

    def render_virtual(self, vpage: VirtualPage, slots: dict[str, list[str]] | None = None) -> str:
        tpl = self._get_template(vpage.template)
        ctx = self._base_context(slots)
        ctx.update(
            {
                "title": vpage.context.get("title") or self.config["site"].get("title", "cianel"),
                "description": vpage.context.get("description") or self.config["site"].get("description", ""),
                "prose_font": self.theme_cfg.get("prose_font", "sans"),
                "active_route": vpage.route,
                "page_url": self._canonical_url(vpage.route),
                "page_license": None,
                **vpage.context,
            }
        )
        return tpl.render(**ctx)
