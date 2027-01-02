"""Built-in `backlinks` plugin: tracks internal cross-references across built pages."""

from __future__ import annotations

import re
from collections import defaultdict
from typing import Any
from urllib.parse import unquote

from cianel.models import PageRecord
from cianel.plugins.protocol import SiteContext, CianelPlugin

_HREF_RE = re.compile(r'href="(/[^"#?]*)(?:[?#][^"]*)?"')
_WIKI_RE = re.compile(r"\[\[([^\]|]+)(?:\|([^\]]+))?\]\]")


class BacklinksPlugin(CianelPlugin):
    name = "backlinks"
    priority = 80

    def _build_index(self, ctx: SiteContext) -> dict[str, list[dict[str, str]]]:
        route_map = {p.route: p for p in ctx.pages}
        stem_map = {p.source.stem.lower(): p for p in ctx.pages}
        incoming: dict[str, dict[str, dict[str, str]]] = defaultdict(dict)

        for src_page in ctx.pages:
            if src_page.extra.get("unlisted"):
                continue
            targets: set[str] = set()
            for href in _HREF_RE.findall(src_page.body_html):
                decoded = unquote(href)
                norm = decoded if decoded.endswith("/") else decoded + "/"
                if norm in route_map and norm != src_page.route:
                    targets.add(norm)
            for match in _WIKI_RE.finditer(src_page.body_html):
                ref_key = match.group(1).strip().lower()
                if ref_key in stem_map:
                    target_route = stem_map[ref_key].route
                    if target_route != src_page.route:
                        targets.add(target_route)
            for t_route in targets:
                incoming[t_route][src_page.route] = {
                    "title": str(src_page.meta.get("title") or src_page.source.stem),
                    "route": src_page.route,
                    "date": str(src_page.meta.get("date") or ""),
                }

        return {k: sorted(v.values(), key=lambda x: x["date"], reverse=True) for k, v in incoming.items()}

    def transform_page(self, ctx: SiteContext, page: PageRecord) -> PageRecord:
        if "backlinks_index" not in ctx.shared_data:
            ctx.shared_data["backlinks_index"] = self._build_index(ctx)
        refs = ctx.shared_data["backlinks_index"].get(page.route, [])
        if refs:
            page.extra["backlinks"] = refs
        return page


def create_plugin(config: dict[str, Any]) -> CianelPlugin:
    return BacklinksPlugin()
