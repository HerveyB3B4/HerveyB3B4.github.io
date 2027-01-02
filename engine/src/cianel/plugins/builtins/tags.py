"""Built-in `tags` plugin: hierarchical Tag Index (/tags/ and /tags/<slug>/)."""

from __future__ import annotations

import heapq
from collections import Counter, defaultdict
from typing import Any

from cianel.models import ContentTypeSpec, PageRecord, VirtualPage
from cianel.plugins.protocol import SiteContext, CianelPlugin
from cianel.text import tag_to_slug  # noqa: F401 - re-exported for compatibility


def expand_hierarchical_tags(tags: list[str], sep: str = "/") -> list[str]:
    """Expand 'a/b/c' into ['a', 'a/b', 'a/b/c'] preserving uniqueness."""
    seen: list[str] = []
    for raw in tags:
        parts = [p.strip() for p in str(raw).split(sep) if p.strip()]
        for i in range(1, len(parts) + 1):
            t = sep.join(parts[:i])
            if t not in seen:
                seen.append(t)
    return seen


class TagsPlugin(CianelPlugin):
    name = "tags"
    priority = 60

    def generate_pages(self, ctx: SiteContext) -> list[VirtualPage]:
        sep = str(self.config.get("separator", "/"))
        min_count = int(self.config.get("min_count", 1))

        tag_pages: dict[str, list[PageRecord]] = defaultdict(list)
        exact_counts: dict[str, int] = defaultdict(int)
        expanded_by_route: dict[str, list[str]] = {}

        for p in ctx.pages:
            if p.extra.get("unlisted"):
                continue
            ct = ctx.content_types.get(p.content_type) or ContentTypeSpec(name=p.content_type)
            if not ct.index_in_tags:
                continue
            raw_tags = [str(t) for t in (p.meta.get("tags") or [])]
            if not raw_tags:
                continue
            expanded = expand_hierarchical_tags(raw_tags, sep=sep)
            expanded_by_route[p.route] = expanded
            for t in raw_tags:
                exact_counts[t] += 1
            for exp_tag in expanded:
                tag_pages[exp_tag].append(p)

        # Build related pages map via inverted tag index (Counter.update + heapq.nlargest).
        related_count = int(self.config.get("related_count", 5))
        if related_count > 0:
            tag_page_routes = {t: [other.route for other in ps] for t, ps in tag_pages.items()}
            page_by_route = {p.route: p for p in ctx.pages}
            date_by_route = {p.route: str(p.meta.get("date") or "") for p in ctx.pages}
            for p in ctx.pages:
                p_tags = expanded_by_route.get(p.route)
                if not p_tags:
                    continue
                overlap_counts: Counter[str] = Counter()
                for t in p_tags:
                    routes = tag_page_routes.get(t)
                    if routes:
                        overlap_counts.update(routes)
                overlap_counts.pop(p.route, None)
                if not overlap_counts:
                    continue
                ranked = heapq.nlargest(
                    related_count,
                    overlap_counts.items(),
                    key=lambda kv: (kv[1], date_by_route[kv[0]], kv[0]),
                )
                p.extra["related_pages"] = [
                    {
                        "title": page_by_route[r].meta.get("title") or page_by_route[r].source.stem,
                        "route": r,
                        "date": date_by_route[r],
                    }
                    for r, _ in ranked
                ]

        # Build sorted tag summaries with collision-free slugs
        used_slugs: set[str] = set()
        generated_tag_routes: dict[str, str] = {}
        tag_items = []
        vpages: list[VirtualPage] = []
        for tag_name in sorted(tag_pages.keys(), key=lambda t: t.lower()):
            pages = sorted(tag_pages[tag_name], key=lambda p: (str(p.meta.get("date") or ""), p.route), reverse=True)
            if len(pages) < min_count:
                continue
            base_slug = tag_to_slug(tag_name)
            slug = base_slug
            suffix = 2
            while slug in used_slugs:
                slug = f"{base_slug}-{suffix}"
                suffix += 1
            used_slugs.add(slug)
            route = f"/tags/{slug}/"
            generated_tag_routes[tag_name] = route
            depth = tag_name.count(sep)
            tag_items.append(
                {
                    "name": tag_name,
                    "label": tag_name.split(sep)[-1],
                    "slug": slug,
                    "depth": depth,
                    "count": len(pages),
                    "exact_count": exact_counts.get(tag_name, 0),
                }
            )
            vpages.append(
                VirtualPage(
                    route=route,
                    template="tag_detail.html",
                    context={
                        "title": f"#{tag_name}",
                        "tag": tag_name,
                        "slug": slug,
                        "items": [
                            {
                                "title": p.meta.get("title") or p.source.stem,
                                "route": p.route,
                                "date": str(p.meta.get("date") or ""),
                                "tags": [str(t) for t in (p.meta.get("tags") or [])],
                                "type": p.content_type,
                            }
                            for p in pages
                        ],
                    },
                )
            )

        ctx.shared_data["tag_routes"] = generated_tag_routes

        # Also prepare flat list for interactive multi-tag AND/OR client-side filtering
        all_tagged_docs = [
            {
                "title": p.meta.get("title") or p.source.stem,
                "route": p.route,
                "date": str(p.meta.get("date") or ""),
                "tags": [str(t) for t in (p.meta.get("tags") or [])],
                "expanded": expanded_by_route[p.route],
            }
            for p in ctx.pages
            if expanded_by_route.get(p.route)
        ]
        all_tagged_docs.sort(key=lambda d: (d["date"], d["route"]), reverse=True)

        vpages.insert(
            0,
            VirtualPage(
                route="/tags/",
                template="tags.html",
                context={
                    "title": "Tags",
                    "tags": tag_items,
                    "all_docs": all_tagged_docs,
                },
            ),
        )
        return vpages


def create_plugin(config: dict[str, Any]) -> CianelPlugin:
    return TagsPlugin()
