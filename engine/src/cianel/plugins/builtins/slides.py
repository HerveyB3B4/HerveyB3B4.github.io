"""Built-in `slides` extension type plugin (demonstrates ContentTypeSpec registration)."""

from __future__ import annotations

from pathlib import Path
from typing import Any

from cianel.models import ContentTypeSpec, PageRecord, PipelineSpec
from cianel.plugins.protocol import SiteContext, CianelPlugin


class SlidesPlugin(CianelPlugin):
    name = "slides"
    priority = 20

    def register_content_types(self, ctx: SiteContext) -> list[ContentTypeSpec]:
        mode = self.config.get("mode", "touying_html")
        pipe_mode = "touying_html" if mode == "touying_html" else "svg_slides"
        return [
            ContentTypeSpec(
                name="slide",
                extensions=(".typ",),
                pipeline=PipelineSpec(
                    name="slide",
                    mode=pipe_mode,  # type: ignore[arg-type]
                    emit_cover=bool(self.config.get("emit_cover", False)),
                    cover_ppi=int(self.config.get("cover_ppi", 144)),
                ),
                template="slide.html",
                index_in_archive=True,
                index_in_tags=True,
                index_in_search=True,
                index_in_feeds=False,
            )
        ]

    def resolve_pipeline(
        self,
        ctx: SiteContext,
        source: Path,
        rel_source: str,
        content_type: str,
    ) -> PipelineSpec | None:
        if content_type != "slide":
            return None
        spec = ctx.content_types.get("slide")
        return spec.pipeline if spec else None

    def transform_page(self, ctx: SiteContext, page: PageRecord) -> PageRecord:
        if page.content_type == "slide":
            page.extra["is_slide"] = True
            page.extra["has_deck_html"] = bool(page.artifacts.get("deck_html"))
            svgs = page.artifacts.get("slide_svgs") or []
            page.extra["has_svg_slides"] = bool(svgs)
            # Expose SVG pages as `#slide-1`..`#slide-N` outline items so core.js syncs the left accordion.
            if svgs and not page.toc:
                raw_titles = page.meta.get("slide_titles")
                page.toc = [
                    {
                        "level": 2,
                        "id": f"slide-{idx}",
                        "text": (
                            str(raw_titles[idx - 1]).strip()
                            if isinstance(raw_titles, list)
                            and idx - 1 < len(raw_titles)
                            and str(raw_titles[idx - 1]).strip()
                            else f"Slide {idx:02d}"
                        ),
                    }
                    for idx in range(1, len(svgs) + 1)
                ]
        return page


def create_plugin(config: dict[str, Any]) -> CianelPlugin:
    return SlidesPlugin()
