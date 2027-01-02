"""Built-in `search` plugin: Pagefind static shards + zero-dep /search-index.json fallback."""

from __future__ import annotations

import json
import shutil
import subprocess
from typing import Any

from cianel.engine.html_post import compute_text_metrics
from cianel.models import ContentTypeSpec, VirtualPage
from cianel.plugins.protocol import SiteContext, CianelPlugin
from cianel.text import encode_url_path


class SearchPlugin(CianelPlugin):
    name = "search"
    priority = 70

    def generate_pages(self, ctx: SiteContext) -> list[VirtualPage]:
        entries = []
        for p in ctx.pages:
            if p.extra.get("unlisted"):
                continue
            ct = ctx.content_types.get(p.content_type) or ContentTypeSpec(name=p.content_type)
            if not ct.index_in_search:
                continue
            entries.append(
                {
                    "title": str(p.meta.get("title") or p.source.stem),
                    "route": encode_url_path(p.route),
                    "date": str(p.meta.get("date") or ""),
                    "type": p.content_type,
                    "tags": [str(t) for t in (p.meta.get("tags") or [])],
                    "summary": str(p.meta.get("summary") or p.meta.get("tldr") or ""),
                    "text": str(p.extra.get("plain_excerpt") or compute_text_metrics(p.body_html)[1]),
                }
            )
        entries.sort(key=lambda e: (e["date"], e["route"]), reverse=True)
        return [
            VirtualPage(
                route="/search-index.json",
                output_rel="search-index.json",
                raw_content=json.dumps(entries, ensure_ascii=False),
            )
        ]

    def post_build(self, ctx: SiteContext) -> None:
        if ctx.is_dev and not ctx.with_search_in_dev:
            return
        engine = str(self.config.get("engine", "auto"))
        if engine == "builtin":
            return
        pf = shutil.which("pagefind")
        if not pf:
            if engine == "pagefind":
                ctx.log("warn", "search.engine='pagefind' requested, but 'pagefind' binary not found; using builtin JSON index.")
            return
        proc = subprocess.run(
            [pf, "--site", str(ctx.out_dir)],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        if proc.returncode != 0:
            ctx.log("warn", f"Pagefind indexing failed: {(proc.stderr or proc.stdout).strip()[:200]}")


def create_plugin(config: dict[str, Any]) -> CianelPlugin:
    return SearchPlugin()
