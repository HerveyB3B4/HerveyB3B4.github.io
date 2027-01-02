"""Core data models for cianel."""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Literal


@dataclass
class TypstPackageMount:
    """Declares a local Typst package (may contain .wasm plugins) to mount into the stage."""

    namespace: str
    name: str
    version: str
    path: Path


@dataclass
class PipelineSpec:
    """Describes how a source document is compiled."""

    name: str = "html"
    mode: Literal["html", "touying_html", "svg_slides"] = "html"
    emit_cover: bool = False
    cover_ppi: int = 144
    extra_inputs: dict[str, str] = field(default_factory=dict)


@dataclass
class ContentTypeSpec:
    """Describes a content type (built-in 'doc', 'slide', or plugin/config-defined)."""

    name: str
    extensions: tuple[str, ...] = (".typ",)
    pipeline: PipelineSpec = field(default_factory=PipelineSpec)
    template: str = "doc.html"
    index_in_archive: bool = True
    index_in_tags: bool = True
    index_in_search: bool = True
    index_in_feeds: bool = True
    typst_pkg: str | None = None


@dataclass
class FolderMeta:
    """Optional directory metadata parsed from _meta.toml.

    `publish` and `pdf` inherit downward to subfolders and documents unless overridden.
    """

    title: str | None = None
    description: str | None = None
    order: int | None = None
    auto_tree: bool | None = None
    tree_root: bool = False
    collapsed: bool = False
    generate_index: bool = True
    publish: bool | None = None
    pdf: bool | None = None


@dataclass
class PageRecord:
    """Represents a single compiled content document."""

    source: Path
    rel_source: str
    content_type: str = "doc"
    folder_group: str = ""
    route: str = "/"
    output_path: Path = field(default_factory=lambda: Path("."))
    meta: dict[str, Any] = field(default_factory=dict)
    body_html: str = ""
    toc: list[dict[str, Any]] = field(default_factory=list)
    extra_styles: list[str] = field(default_factory=list)
    artifacts: dict[str, str] = field(default_factory=dict)
    extra: dict[str, Any] = field(default_factory=dict)
    deps: list[str] = field(default_factory=list)
    cache_hit: bool = False
    pipeline: PipelineSpec = field(default_factory=PipelineSpec)


@dataclass
class VirtualPage:
    """Represents a plugin-generated HTML page or raw asset (RSS/Sitemap/JSON)."""

    route: str
    template: str = "blank.html"
    context: dict[str, Any] = field(default_factory=dict)
    output_rel: str | None = None
    raw_content: str | None = None
    content_type: str = "virtual"


@dataclass
class SlotInjection:
    """HTML snippet injected into a named theme template slot."""

    slot: Literal[
        "head_end",
        "body_start",
        "navbar_end",
        "article_header_end",
        "article_footer_start",
        "sidebar_right_end",
        "footer_end",
        "body_end",
    ]
    html: str
    priority: int = 100
    when_types: tuple[str, ...] | None = None


@dataclass
class BuildStats:
    """Timing and cache telemetry returned from SiteBuilder.build()."""

    total_scanned: int = 0
    total_published: int = 0
    skipped_unpublished: int = 0
    cache_hits: int = 0
    compiled: int = 0
    bundle_batches: int = 0
    bundle_fallbacks: int = 0
    slide_svg_compiled: int = 0
    cover_compiled: int = 0
    pdf_compiled: int = 0
    mode_used: str = "parallel"
    timings_ms: dict[str, float] = field(default_factory=dict)
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)

    @property
    def hit_rate(self) -> float:
        denom = self.cache_hits + self.compiled
        return (self.cache_hits / denom * 100.0) if denom else 100.0

    @property
    def total_ms(self) -> float:
        return sum(self.timings_ms.values())
