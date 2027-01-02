"""Public 8-hook plugin interface for cianel system plugins."""

from __future__ import annotations

from pathlib import Path
from typing import Any, Protocol

from cianel.models import (
    ContentTypeSpec,
    PageRecord,
    PipelineSpec,
    SlotInjection,
    TypstPackageMount,
    VirtualPage,
)


class SiteContext(Protocol):
    root: Path
    content_dir: Path
    out_dir: Path
    cache_dir: Path
    config: dict[str, Any]
    is_dev: bool
    content_types: dict[str, ContentTypeSpec]
    pages: list[PageRecord]
    folder_metas: dict[str, Any]
    shared_data: dict[str, Any]
    with_search_in_dev: bool

    def write_data_json(self, filename: str, data: Any) -> Path: ...
    def log(self, level: str, message: str) -> None: ...


class CianelPlugin:
    """Base class for built-in, local (plugins/), and entry-point plugins."""

    name: str = "unnamed"
    priority: int = 100

    def __init__(self) -> None:
        self.config: dict[str, Any] = {}

    def setup(self, plugin_config: dict[str, Any]) -> None:
        self.config = dict(plugin_config)

    def register_typst_packages(self, ctx: SiteContext) -> list[TypstPackageMount]:
        return []

    def register_content_types(self, ctx: SiteContext) -> list[ContentTypeSpec]:
        return []

    def resolve_pipeline(
        self,
        ctx: SiteContext,
        source: Path,
        rel_source: str,
        content_type: str,
    ) -> PipelineSpec | None:
        return None

    def before_build(self, ctx: SiteContext) -> None:
        return None

    def transform_page(self, ctx: SiteContext, page: PageRecord) -> PageRecord:
        return page

    def generate_pages(self, ctx: SiteContext) -> list[VirtualPage]:
        return []

    def inject_slots(self, ctx: SiteContext, page: PageRecord | VirtualPage) -> list[SlotInjection]:
        return []

    def post_build(self, ctx: SiteContext) -> None:
        return None
