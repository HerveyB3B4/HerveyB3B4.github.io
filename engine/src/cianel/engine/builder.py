"""Main build orchestrator tying scanner, packager, cache, compiler, bundler, plugins, and theme."""

from __future__ import annotations

import json
import os
import re
import shutil
import time
from collections.abc import Callable
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Any, TypeVar
from urllib.parse import unquote

from cianel import __version__
from cianel.config import load_config, resolve_base_path
from cianel.engine.bundler import compile_html_bundle_batch
from cianel.engine.cache import CacheStore, _atomic_replace_text, retry_on_lock, sha256_text
from cianel.engine.compiler import (
    compile_cover_png,
    compile_html_single,
    compile_pdf_single,
    compile_slide_svgs,
    get_typst_version,
    query_paged_meta,
)
from cianel.engine.graph import DependencyGraph
from cianel.engine.html_post import compute_text_metrics
from cianel.engine.packager import stage_packages
from cianel.engine.scanner import (
    ScannedFile,
    compute_route,
    git_changed_files,
    load_local_only_patterns,
    matches_any,
    scan_content,
)
from cianel.models import (
    BuildStats,
    ContentTypeSpec,
    FolderMeta,
    PageRecord,
    PipelineSpec,
    VirtualPage,
)
from cianel.plugins.manager import PluginManager
from cianel.theme.loader import ThemeBundle, load_theme
from cianel.theme.renderer import ThemeRenderer

_INTERNAL_HREF_RE = re.compile(r'href="(/[^"#?]*)', re.IGNORECASE)
_T = TypeVar("_T")
_R = TypeVar("_R")


def _run_jobs(
    fn: Callable[[_T], _R],
    items: list[_T],
    max_workers: int,
    min_parallel: int = 2,
) -> list[_R]:
    if len(items) < min_parallel or max_workers <= 1:
        return [fn(item) for item in items]
    with ThreadPoolExecutor(max_workers=min(max_workers, len(items))) as pool:
        return list(pool.map(fn, items))


def _ensure_within_out_dir(out_dir: Path, target: Path) -> Path:
    resolved = target.resolve()
    if not resolved.is_relative_to(out_dir):
        raise ValueError(f"Output path escapes output directory '{out_dir}': {target}")
    return resolved


class BuildContext:
    """SiteContext passed to every plugin lifecycle hook."""

    def __init__(
        self,
        root: Path,
        content_dir: Path,
        out_dir: Path,
        cache_dir: Path,
        config: dict[str, Any],
        is_dev: bool,
        content_types: dict[str, ContentTypeSpec],
    ) -> None:
        self.root = root
        self.content_dir = content_dir
        self.out_dir = out_dir
        self.cache_dir = cache_dir
        self.config = config
        self.is_dev = is_dev
        self.content_types = content_types
        self.pages: list[PageRecord] = []
        self.folder_metas: dict[str, Any] = {}
        self.shared_data: dict[str, Any] = {}
        self.data_dir = cache_dir / "data"
        self.logs: list[tuple[str, str]] = []
        self.with_search_in_dev = False
        self.stage_dir: Path | None = None

    def write_data_json(self, filename: str, data: Any) -> Path:
        self.data_dir.mkdir(parents=True, exist_ok=True)
        path = self.data_dir / filename
        path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
        return path

    def log(self, level: str, message: str) -> None:
        self.logs.append((level, message))


def _inherit_folder_flag(
    folder_group: str,
    folder_metas: dict[str, FolderMeta],
    attr: str,
) -> bool | None:
    """Walk upward from `folder_group` (`a/b/c` -> `a/b` -> `a` -> ``) for the nearest boolean `_meta.toml` flag."""
    cur = folder_group
    while cur:
        fm = folder_metas.get(cur)
        if fm is not None:
            val = getattr(fm, attr, None)
            if val is not None:
                return bool(val)
        if "/" not in cur:
            break
        cur = cur.rsplit("/", 1)[0]
    root_fm = folder_metas.get("")
    if root_fm is not None:
        val = getattr(root_fm, attr, None)
        if val is not None:
            return bool(val)
    return None


def _resolve_publish_state(
    rel_source: str,
    folder_group: str,
    meta: dict[str, Any],
    folder_metas: dict[str, FolderMeta],
    default_publish: bool,
    local_only_patterns: list[str],
    include_local: bool,
) -> tuple[bool, bool]:
    """Return `(should_build, is_public)` using the 3-level visibility cascade.

    Priority (high -> low):
      1. Doc `draft: true` -> not public
      2. Doc explicit `publish: true/false`
      3. Nearest ancestor `_meta.toml` `publish = true/false`
      4. `[publish].local_only` glob match -> not public
      5. `[publish].default_publish` (blacklist=True, whitelist=False)
    In `cianel dev` or `cianel build --local`, non-public docs still build with `[LOCAL]` / `[DRAFT]`.
    """
    if meta.get("draft") is True:
        is_public = False
    elif meta.get("publish") is False:
        is_public = False
    elif meta.get("publish") is True:
        is_public = True
    else:
        inherited = _inherit_folder_flag(folder_group, folder_metas, "publish")
        if inherited is not None:
            is_public = inherited
        elif matches_any(rel_source, local_only_patterns):
            is_public = False
        else:
            is_public = default_publish
    return (True if include_local else is_public), is_public


def _resolve_pdf_enabled(
    rec: PageRecord,
    folder_metas: dict[str, FolderMeta],
    default_pdf: bool,
) -> bool:
    """Resolve opt-in web PDF download button: doc `pdf` -> nearest `_meta.toml` `pdf` -> `[build].pdf`."""
    explicit = rec.meta.get("pdf")
    if explicit is False:
        return False
    if explicit is True:
        return True
    inherited = _inherit_folder_flag(rec.folder_group, folder_metas, "pdf")
    if inherited is not None:
        return inherited
    return default_pdf


def _prune_orphans(out_dir: Path, manifest_path: Path, current_files: set[str]) -> None:
    """Remove files previously emitted into _site/ that no longer belong to the full build."""
    previous: set[str] = set()
    if manifest_path.is_file():
        try:
            loaded = json.loads(manifest_path.read_text(encoding="utf-8"))
            if isinstance(loaded, list):
                previous = {str(x) for x in loaded}
        except (OSError, json.JSONDecodeError):
            previous = set()
    for stale_rel in previous - current_files:
        stale_path = out_dir / stale_rel
        if stale_path.is_file():
            retry_on_lock(lambda p=stale_path: p.unlink(missing_ok=True))
            parent = stale_path.parent
            while parent != out_dir and parent.is_dir():
                try:
                    parent.rmdir()
                except OSError:
                    break
                parent = parent.parent
    _atomic_replace_text(manifest_path, json.dumps(sorted(current_files), separators=(",", ":")))


def _write_if_changed(path: Path, content: str) -> None:
    data = content.encode("utf-8")
    if path.is_file():
        try:
            if path.stat().st_size == len(data) and path.read_bytes() == data:
                return
        except OSError:
            pass
    path.parent.mkdir(parents=True, exist_ok=True)
    retry_on_lock(lambda: path.write_bytes(data), max_retries=5)


def _compute_env_hash(
    config: dict[str, Any],
    stage_dir: Path,
    cache: CacheStore | None = None,
    extra: str = "",
) -> str:
    typst_cfg = config.get("typst", {})
    payload = {
        "features": typst_cfg.get("features", ["html"]),
        "use_system_fonts": typst_cfg.get("use_system_fonts", False),
        "font_paths": typst_cfg.get("font_paths", []),
        "extra_inputs": typst_cfg.get("extra_inputs", {}),
        "extra": extra,
    }
    pkg_hashes: list[str] = []
    for sub in ("cianel", "cianel-plugin"):
        sub_dir = stage_dir / sub
        if sub_dir.is_dir():
            for p in sorted(sub_dir.rglob("*")):
                if p.is_file():
                    digest = cache.hash_file_cached(p) if cache is not None else None
                    if digest is None:
                        from cianel.engine.cache import sha256_file
                        digest = sha256_file(p)
                    pkg_hashes.append(f"{p.relative_to(stage_dir).as_posix()}:{digest}")
    return sha256_text(json.dumps(payload, sort_keys=True) + "|" + "|".join(pkg_hashes))


# Slide detection regexes operate on the first 4 KB *after* stripping code/comments so
# prose or tutorial snippets mentioning `touying-html` or `#slide-meta(...)` never
# misclassify a regular doc or switch an SVG deck into plain HTML export.
# 匹配规则会先剔除代码块/行内代码/注释，避免文档正文或示例里提到 `touying-html` 时误判。
_CODE_OR_COMMENT_RE = re.compile(
    r"```(?:.*?```|.*\Z)"  # fenced code block (``` ... ``` or unclosed tail)
    r"|`[^`\n]*`"         # inline code span (`...`)
    r"|^\s*//[^\n]*",     # full-line Typst comment (// ...)
    re.S | re.M,
)
# Matches `#import "...touying..."` / `#import "...touying-html..."` at line start.
_SLIDE_IMPORT_RE = re.compile(r'(?m)^\s*#?import\s+"[^"]*(?:touying|touying-html)[^"]*"')
# Matches a top-level `#slide-meta(...)` call at line start.
_SLIDE_META_CALL_RE = re.compile(r"(?m)^\s*#?slide-meta\s*\(")
# Matches explicit `type: "slide"` inside doc/meta options.
_SLIDE_TYPE_RE = re.compile(r'\btype\s*:\s*"slide"')
# Matches an active `#import "...touying-html..."` opting into HTML deck export.
_TOUYING_HTML_IMPORT_RE = re.compile(r'(?m)^\s*#?import\s+"[^"]*touying-html[^"]*"')
# Matches explicit `slide_mode: "touying_html"` / `slide_mode: "svg_slides"` overrides.
_TOUYING_HTML_MODE_RE = re.compile(r'\bslide_mode\s*:\s*"touying_html"')
_SLIDE_MODE_SVG_RE = re.compile(r'\bslide_mode\s*:\s*"svg_slides"')


def _strip_typst_code(head: str) -> str:
    """Remove fenced/inline code spans and full-line comments before heuristic matching."""
    return _CODE_OR_COMMENT_RE.sub("", head)


def _guess_content_type_from_source(source: Path, registered: dict[str, ContentTypeSpec]) -> str:
    for ct in registered.values():
        if ct.name != "doc" and source.suffix.lower() in ct.extensions and ".typ" not in ct.extensions:
            return ct.name
    if source.suffix.lower() == ".typ":
        try:
            head = _strip_typst_code(source.read_text(encoding="utf-8")[:4000])
        except OSError:
            return "doc"
        if _SLIDE_IMPORT_RE.search(head) or _SLIDE_META_CALL_RE.search(head) or _SLIDE_TYPE_RE.search(head):
            if "slide" in registered:
                return "slide"
    return "doc"


def _wants_touying_html(path: Path) -> bool:
    try:
        head = _strip_typst_code(path.read_text(encoding="utf-8")[:4000])
    except OSError:
        return False
    if _SLIDE_MODE_SVG_RE.search(head):
        return False
    return bool(_TOUYING_HTML_IMPORT_RE.search(head) or _TOUYING_HTML_MODE_RE.search(head))


class SiteBuilder:
    """Orchestrates full, incremental, selective, and dev rebuilds."""

    def __init__(self, root: Path, is_dev: bool = False) -> None:
        self.root = root.resolve()
        self.is_dev = is_dev
        self.config = load_config(self.root)
        self.build_cfg = self.config["build"]
        self.content_dir = (self.root / self.build_cfg["content_dir"]).resolve()
        self.out_dir = (self.root / self.build_cfg["out_dir"]).resolve()
        self.cache_dir = (self.root / self.build_cfg["cache_dir"]).resolve()
        self.dep_graph = DependencyGraph()
        self.typst_version = get_typst_version(self.config["typst"]["binary"])
        self.cache = CacheStore(self.cache_dir, self.typst_version, __version__)
        self._theme_bundle_cache: dict[tuple[str, str, str, bool], ThemeBundle] = {}

    def _base_worker_args(self, stage_dir: Path) -> dict[str, Any]:
        typst_cfg = self.config["typst"]
        font_paths = [str((self.root / fp).resolve()) for fp in typst_cfg.get("font_paths", [])]
        return {
            "binary": typst_cfg["binary"],
            "root": str(self.root),
            "package_path": str(stage_dir),
            "use_system_fonts": bool(typst_cfg.get("use_system_fonts", False)),
            "font_paths": font_paths,
            "features": list(typst_cfg.get("features", ["html"])),
            "inputs": dict(typst_cfg.get("extra_inputs", {})),
        }

    def _page_out_path(self, route: str) -> Path:
        if route == "/":
            return self.out_dir / "index.html"
        if route in ("/404/", "/404.html"):
            return self.out_dir / "404.html"
        return self.out_dir / route.strip("/") / "index.html"

    def _make_record(
        self,
        sf: ScannedFile,
        meta: dict[str, Any],
        ct_name: str,
        pipeline: PipelineSpec,
        body_html: str = "",
        toc: list[dict[str, Any]] | None = None,
        extra_styles: list[str] | None = None,
        extra: dict[str, Any] | None = None,
        deps: list[str] | None = None,
        cache_hit: bool = False,
    ) -> PageRecord:
        route = compute_route(sf.rel_source, meta.get("slug"), meta.get("route"))
        dep_list = list(deps or [])
        if self.is_dev:
            self.dep_graph.update(sf.rel_source, [Path(d) for d in dep_list])
        return PageRecord(
            source=sf.source,
            rel_source=sf.rel_source,
            content_type=ct_name,
            folder_group=sf.folder_group,
            route=route,
            output_path=self._page_out_path(route),
            meta=meta,
            body_html=body_html,
            toc=list(toc or []),
            extra_styles=list(extra_styles or []),
            extra=dict(extra or {}),
            deps=dep_list,
            cache_hit=cache_hit,
            pipeline=pipeline,
        )

    def _partition_documents(
        self,
        documents: list[ScannedFile],
        pm: PluginManager,
        ctx: BuildContext,
        env_hash: str,
        svg_env_hash: str,
        deck_env_hash: str,
        no_cache: bool,
        stats: BuildStats,
    ) -> tuple[
        dict[str, PageRecord],
        list[tuple[ScannedFile, str, PipelineSpec]],
        list[tuple[ScannedFile, str, PipelineSpec]],
        list[tuple[ScannedFile, str, PipelineSpec]],
    ]:
        """Phase 4a: split scanned files into warm cache hits vs dirty compile queues."""
        records_by_rel: dict[str, PageRecord] = {}
        dirty_html: list[tuple[ScannedFile, str, PipelineSpec]] = []
        dirty_slides_html: list[tuple[ScannedFile, str, PipelineSpec]] = []
        dirty_slides_svg: list[tuple[ScannedFile, str, PipelineSpec]] = []

        for sf in documents:
            # Fast path on warm builds: only trust cached meta.type when the source hash still matches.
            cached_entry = self.cache.entries.get(sf.rel_source) if not no_cache else None
            cached_type = ""
            if cached_entry is not None:
                cached_src_hash = cached_entry.get("source_hash")
                if cached_src_hash and self.cache.hash_file_cached(sf.source) == cached_src_hash:
                    cached_type = str(cached_entry.get("meta", {}).get("type") or "")
            guessed_type = (
                cached_type
                if cached_type in ctx.content_types
                else _guess_content_type_from_source(sf.source, ctx.content_types)
            )
            pipeline = pm.resolve_pipeline(ctx, sf.source, sf.rel_source, guessed_type)
            if pipeline is None:
                ct_spec = ctx.content_types.get(guessed_type) or ctx.content_types.get("doc")
                pipeline = ct_spec.pipeline if ct_spec else PipelineSpec(name="html")

            if pipeline.mode in ("touying_html", "svg_slides"):
                try_deck = pipeline.mode == "touying_html" and _wants_touying_html(sf.source)
                if not no_cache and cached_entry is not None:
                    if try_deck:
                        cached_deck = self.cache.is_artifact_fresh(sf.rel_source, "deck_html", sf.source, deck_env_hash)
                        if cached_deck is not None:
                            meta = dict(cached_entry.get("meta", {}))
                            records_by_rel[sf.rel_source] = self._make_record(
                                sf, meta, str(meta.get("type") or "slide"), pipeline,
                                extra={"_cached_deck_file": str(cached_deck)},
                                deps=list(cached_entry.get("deps", {}).keys()),
                                cache_hit=True,
                            )
                            stats.cache_hits += 1
                            continue
                    else:
                        cached_svgs = self.cache.is_artifact_dir_fresh(sf.rel_source, "slide_svgs", sf.source, svg_env_hash)
                        if cached_svgs is not None:
                            svg_dir, svg_files = cached_svgs
                            meta = dict(cached_entry.get("meta", {}))
                            records_by_rel[sf.rel_source] = self._make_record(
                                sf, meta, str(meta.get("type") or "slide"), pipeline,
                                extra={"_cached_svg_dir": str(svg_dir), "_cached_svg_files": svg_files},
                                deps=list(cached_entry.get("deps", {}).keys()),
                                cache_hit=True,
                            )
                            stats.cache_hits += 1
                            continue

                (dirty_slides_html if try_deck else dirty_slides_svg).append((sf, guessed_type, pipeline))
                continue

            if not no_cache and pipeline.mode == "html":
                cached = self.cache.is_html_fresh(sf.rel_source, sf.source, env_hash)
                if cached is not None:
                    body_html, extra_styles = self.cache.read_fragment(cached)
                    meta = dict(cached.get("meta", {}))
                    cached_extra: dict[str, Any] = {}
                    if "reading_minutes" in cached:
                        cached_extra["reading_minutes"] = int(cached["reading_minutes"])
                    if "plain_excerpt" in cached:
                        cached_extra["plain_excerpt"] = str(cached["plain_excerpt"])
                    records_by_rel[sf.rel_source] = self._make_record(
                        sf, meta, str(meta.get("type") or guessed_type), pipeline,
                        body_html=body_html,
                        toc=list(cached.get("toc", [])),
                        extra_styles=extra_styles,
                        extra=cached_extra,
                        deps=list(cached.get("deps", {}).keys()),
                        cache_hit=True,
                    )
                    stats.cache_hits += 1
                    continue

            dirty_html.append((sf, guessed_type, pipeline))

        return records_by_rel, dirty_html, dirty_slides_html, dirty_slides_svg

    def _compile_dirty(
        self,
        records_by_rel: dict[str, PageRecord],
        dirty_html: list[tuple[ScannedFile, str, PipelineSpec]],
        dirty_slides_html: list[tuple[ScannedFile, str, PipelineSpec]],
        dirty_slides_svg: list[tuple[ScannedFile, str, PipelineSpec]],
        base_args: dict[str, Any],
        env_hash: str,
        svg_env_hash: str,
        deck_env_hash: str,
        mode: str,
        max_workers: int,
        bundle_threshold: int,
        bundle_batch_size: int,
        stats: BuildStats,
    ) -> None:
        """Phase 4b: compile dirty HTML docs (bundle or ThreadPoolExecutor) and slide decks."""
        use_bundle = mode == "bundle" or (mode == "auto" and len(dirty_html) > bundle_threshold)
        stats.mode_used = "bundle" if (use_bundle and dirty_html) else "parallel"

        compiled_results: list[dict[str, Any]] = []
        fallback_items: list[tuple[ScannedFile, str, PipelineSpec]] = []

        if dirty_html and use_bundle:
            chunks = [dirty_html[i : i + bundle_batch_size] for i in range(0, len(dirty_html), bundle_batch_size)]
            batches = [
                {
                    **base_args,
                    "batch_id": b_idx,
                    "bundles_dir": str(self.cache_dir / "bundles"),
                    "items": [{"source": str(sf.source), "rel_source": sf.rel_source} for sf, _, _ in chunk],
                }
                for b_idx, chunk in enumerate(chunks)
            ]
            stats.bundle_batches = len(batches)
            batch_outs = _run_jobs(compile_html_bundle_batch, batches, max_workers)

            for chunk, bout in zip(chunks, batch_outs):
                if bout.get("ok"):
                    compiled_results.extend(bout["results"])
                else:
                    stats.bundle_fallbacks += 1
                    fallback_items.extend(chunk)
        else:
            fallback_items.extend(dirty_html)

        single_jobs: list[tuple[ScannedFile, str, PipelineSpec, dict[str, Any]]] = [
            (sf, ct_name, pipe, {**base_args, "source": str(sf.source), "rel_source": sf.rel_source})
            for sf, ct_name, pipe in fallback_items
        ]
        single_jobs.extend(
            (
                sf,
                ct_name,
                pipe,
                {
                    **base_args,
                    "source": str(sf.source),
                    "rel_source": sf.rel_source,
                    "keep_raw": True,
                    "inputs": {**base_args["inputs"], **pipe.extra_inputs},
                },
            )
            for sf, ct_name, pipe in dirty_slides_html
        )

        if single_jobs:
            job_args = [ja for _, _, _, ja in single_jobs]
            single_outs = _run_jobs(compile_html_single, job_args, max_workers, min_parallel=3)

            for (sf, ct_name, pipe, _), res in zip(single_jobs, single_outs):
                if not res.get("ok") and pipe.mode == "touying_html":
                    # Graceful fallback: render as multi-page inline SVG deck (never PDF).
                    dirty_slides_svg.append((sf, ct_name, pipe))
                    stats.warnings.append(f"Slide '{sf.rel_source}' fell back to SVG deck mode.")
                    continue
                compiled_results.append(res)

        sf_lookup = {
            sf.rel_source: (sf, ct_name, pipe)
            for sf, ct_name, pipe in (dirty_html + dirty_slides_html + dirty_slides_svg)
        }

        for res in compiled_results:
            rel = res["rel_source"]
            if not res.get("ok"):
                stats.errors.append(f"{rel}: {res.get('error', 'unknown compile error')}")
                continue
            sf, guessed_type, pipe = sf_lookup[rel]
            meta = dict(res.get("meta") or {})
            meta.setdefault("title", sf.source.stem)
            ct_name = str(meta.get("type") or guessed_type)
            dep_paths = [Path(d) for d in res.get("deps", [])]
            is_deck = bool(res.get("raw_html"))
            body_html = "" if is_deck else res.get("body_html", "")
            reading_minutes, plain_excerpt = (1, "") if is_deck else compute_text_metrics(body_html)
            self.cache.store_html(
                rel_source=rel,
                source_path=sf.source,
                env_hash=deck_env_hash if is_deck else env_hash,
                body_html=body_html,
                meta=meta,
                toc=[] if is_deck else res.get("toc", []),
                extra_styles=[] if is_deck else res.get("extra_styles", []),
                dep_paths=dep_paths,
                reading_minutes=reading_minutes,
                plain_excerpt=plain_excerpt,
            )
            extra: dict[str, Any] = {} if is_deck else {"reading_minutes": reading_minutes, "plain_excerpt": plain_excerpt}
            if is_deck:
                deck_cache_path = self.cache.artifacts_dir / f"{sha256_text(rel)[:16]}.deck.html"
                deck_cache_path.parent.mkdir(parents=True, exist_ok=True)
                deck_cache_path.write_text(res["raw_html"], encoding="utf-8")
                self.cache.store_artifact(rel, "deck_html", sf.source, deck_env_hash, deck_cache_path, dep_paths)
                extra["_cached_deck_file"] = str(deck_cache_path)
            records_by_rel[rel] = self._make_record(
                sf, meta, ct_name, pipe,
                body_html=body_html,
                toc=[] if is_deck else list(res.get("toc", [])),
                extra_styles=[] if is_deck else list(res.get("extra_styles", [])),
                extra=extra,
                deps=res.get("deps", []),
                cache_hit=False,
            )
            stats.compiled += 1

        for sf, _, pipe in dirty_slides_svg:
            paged_meta = query_paged_meta({**base_args, "source": str(sf.source), "use_system_fonts": True})
            if "_query_error" in paged_meta:
                stats.errors.append(f"{sf.rel_source}: metadata query failed: {paged_meta['_query_error']}")
                continue
            paged_meta.setdefault("type", "slide")
            paged_meta.setdefault("title", sf.source.stem)
            key_dir = self.cache.artifacts_dir / f"{sha256_text(sf.rel_source)[:16]}_svgs"
            sres = compile_slide_svgs(
                {
                    **base_args,
                    "source": str(sf.source),
                    "rel_source": sf.rel_source,
                    "output_dir": str(key_dir),
                    "slide_use_system_fonts": True,
                }
            )
            if not sres.get("ok"):
                stats.errors.append(f"{sf.rel_source}: {sres.get('error', 'SVG slide compile failed')}")
                continue
            svg_files = list(sres.get("files") or [])
            if not svg_files:
                stats.errors.append(f"{sf.rel_source}: SVG slide compile produced no pages.")
                continue
            dep_paths = [Path(d) for d in sres.get("deps", [])]
            if sf.source not in dep_paths:
                dep_paths.append(sf.source)
            self.cache.store_html(
                rel_source=sf.rel_source,
                source_path=sf.source,
                env_hash=svg_env_hash,
                body_html="",
                meta=paged_meta,
                toc=[],
                extra_styles=[],
                dep_paths=dep_paths,
            )
            self.cache.store_artifact_dir(
                sf.rel_source, "slide_svgs", sf.source, svg_env_hash, key_dir, svg_files, dep_paths
            )
            records_by_rel[sf.rel_source] = self._make_record(
                sf, paged_meta, str(paged_meta.get("type") or "slide"), pipe,
                extra={"_cached_svg_dir": str(key_dir), "_cached_svg_files": svg_files},
                deps=[str(d) for d in dep_paths],
                cache_hit=False,
            )
            stats.compiled += 1
            stats.slide_svg_compiled += 1

    def _copy_page_artifacts(
        self,
        published: list[PageRecord],
        folder_metas: dict[str, FolderMeta],
        env_hash: str,
        base_args: dict[str, Any],
        no_cache: bool,
        max_workers: int,
        stats: BuildStats,
    ) -> set[str]:
        """Phase 6: copy pure-web slide SVGs/HTML decks, optional PNG covers, and opt-in downloadable PDFs."""
        written_rels: set[str] = set()
        default_pdf = bool(self.build_cfg.get("pdf", False))
        pdf_targets: list[tuple[PageRecord, str]] = []

        for rec in published:
            cached_deck = rec.extra.pop("_cached_deck_file", None)
            if cached_deck and Path(cached_deck).is_file():
                dst_deck = rec.output_path.parent / "deck.html"
                dst_deck.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(cached_deck, dst_deck)
                rec.artifacts["deck_html"] = f"{rec.route}deck.html"
                written_rels.add(dst_deck.relative_to(self.out_dir).as_posix())

            cached_svg_dir = rec.extra.pop("_cached_svg_dir", None)
            cached_svg_files = rec.extra.pop("_cached_svg_files", None)
            if cached_svg_dir and cached_svg_files:
                src_svg_dir = Path(cached_svg_dir)
                rec.output_path.parent.mkdir(parents=True, exist_ok=True)
                svg_urls: list[str] = []
                for fname in cached_svg_files:
                    src_f = src_svg_dir / fname
                    if src_f.is_file():
                        dst_f = rec.output_path.parent / fname
                        shutil.copy2(src_f, dst_f)
                        svg_urls.append(f"{rec.route}{fname}")
                        written_rels.add(dst_f.relative_to(self.out_dir).as_posix())
                if svg_urls:
                    rec.artifacts["slide_svgs"] = svg_urls

            wants_cover = bool(
                rec.meta.get("emit_cover")
                or (rec.pipeline.emit_cover and rec.meta.get("emit_cover") is not False)
            )
            if wants_cover and not self.is_dev:
                cov_env_hash = sha256_text(f"{env_hash}|cover-{rec.pipeline.cover_ppi}")
                cached_cov = self.cache.is_artifact_fresh(rec.rel_source, "cover", rec.source, cov_env_hash)
                if cached_cov is None or no_cache:
                    art_cov = self.cache.artifacts_dir / f"{sha256_text(rec.rel_source)[:16]}.png"
                    cres = compile_cover_png(
                        {
                            **base_args,
                            "use_system_fonts": True,
                            "source": str(rec.source),
                            "rel_source": rec.rel_source,
                            "output": str(art_cov),
                            "ppi": rec.pipeline.cover_ppi,
                        }
                    )
                    if cres.get("ok"):
                        self.cache.store_artifact(
                            rec.rel_source,
                            "cover",
                            rec.source,
                            cov_env_hash,
                            art_cov,
                            [Path(d) for d in cres.get("deps", [])],
                        )
                        cached_cov = art_cov
                        stats.cover_compiled += 1
                if cached_cov is not None:
                    dst_cov = rec.output_path.parent / "cover.png"
                    dst_cov.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(cached_cov, dst_cov)
                    rec.artifacts["cover"] = f"{rec.route}cover.png"
                    written_rels.add(dst_cov.relative_to(self.out_dir).as_posix())

            # Collect pages opting into a downloadable PDF (3-level cascade: doc -> _meta.toml -> [build].pdf).
            if _resolve_pdf_enabled(rec, folder_metas, default_pdf):
                pdf_stem = (
                    rec.folder_group.rsplit("/", 1)[-1]
                    if rec.source.stem.lower() == "index" and rec.folder_group
                    else rec.source.stem
                )
                pdf_targets.append((rec, f"{pdf_stem}.pdf"))

        if pdf_targets:
            pdf_env_hash = sha256_text(env_hash + "|pdf")
            pdf_ready: dict[str, Path] = {}
            pdf_dirty: list[tuple[PageRecord, str, dict[str, Any]]] = []

            for rec, pdf_name in pdf_targets:
                cached_pdf = (
                    None
                    if no_cache
                    else self.cache.is_artifact_fresh(rec.rel_source, "pdf", rec.source, pdf_env_hash)
                )
                if cached_pdf is not None:
                    pdf_ready[rec.rel_source] = cached_pdf
                else:
                    art_pdf = self.cache.artifacts_dir / f"{sha256_text(rec.rel_source)[:16]}.pdf"
                    pdf_dirty.append(
                        (
                            rec,
                            pdf_name,
                            {
                                **base_args,
                                "use_system_fonts": True,  # enable CJK glyphs in exported PDFs
                                "source": str(rec.source),
                                "rel_source": rec.rel_source,
                                "output": str(art_pdf),
                            },
                        )
                    )

            if pdf_dirty:
                job_args = [ja for _, _, ja in pdf_dirty]
                pdf_outs = _run_jobs(compile_pdf_single, job_args, max_workers)
                for (rec, _, ja), pres in zip(pdf_dirty, pdf_outs):
                    if pres.get("ok"):
                        art_pdf = Path(ja["output"])
                        self.cache.store_artifact(
                            rec.rel_source,
                            "pdf",
                            rec.source,
                            pdf_env_hash,
                            art_pdf,
                            [Path(d) for d in pres.get("deps", [])],
                        )
                        pdf_ready[rec.rel_source] = art_pdf
                        stats.pdf_compiled += 1
                    else:
                        stats.errors.append(f"{rec.rel_source} (pdf): {pres.get('error', 'PDF compile failed')}")

            for rec, pdf_name in pdf_targets:
                src_pdf = pdf_ready.get(rec.rel_source)
                if src_pdf is not None and src_pdf.is_file():
                    dst_pdf = rec.output_path.parent / pdf_name
                    dst_pdf.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(src_pdf, dst_pdf)
                    rec.artifacts["pdf"] = f"{rec.route}{pdf_name}"
                    written_rels.add(dst_pdf.relative_to(self.out_dir).as_posix())

        return written_rels

    def _synthesize_builtin_pages(self, ctx: BuildContext, virtual_pages: list[VirtualPage]) -> None:
        """Ensure default homepage (`/`), `404.html`, and GitHub Pages `.nojekyll` exist."""
        has_home = any(p.route == "/" for p in ctx.pages) or any(v.route == "/" for v in virtual_pages)
        if not has_home:
            recent = [
                p
                for p in ctx.pages
                if not p.extra.get("unlisted")
                and p.route != "/"
                and ctx.content_types.get(p.content_type, ContentTypeSpec(name="doc")).index_in_archive
            ]
            recent.sort(key=lambda p: str(p.meta.get("date") or ""), reverse=True)
            tag_counts: dict[str, int] = {}
            for p in recent:
                for t in p.meta.get("tags") or []:
                    tag_counts[str(t)] = tag_counts.get(str(t), 0) + 1
            home_cfg = self.config.get("home", {})
            recent_limit = int(home_cfg.get("recent_limit", 8))
            top_tags_limit = int(home_cfg.get("top_tags_limit", 10))
            top_tags = sorted(tag_counts.items(), key=lambda kv: (-kv[1], kv[0]))[:top_tags_limit]
            virtual_pages.insert(
                0,
                VirtualPage(
                    route="/",
                    template="home.html",
                    context={
                        "profile": self.config.get("profile", {}),
                        "recent_pages": recent[:recent_limit],
                        "top_tags": top_tags,
                        "total_count": len(recent),
                    },
                ),
            )

        if not any(p.route in ("/404/", "/404.html") for p in ctx.pages) and not any(
            v.output_rel == "404.html" for v in virtual_pages
        ):
            virtual_pages.append(
                VirtualPage(
                    route="/404.html",
                    template="404.html",
                    output_rel="404.html",
                    context={"title": "404 · Page not found"},
                )
            )
        if not any(v.output_rel == ".nojekyll" for v in virtual_pages):
            virtual_pages.append(VirtualPage(route="/.nojekyll", output_rel=".nojekyll", raw_content=""))

    def _audit_internal_links(
        self,
        ctx: BuildContext,
        virtual_pages: list[VirtualPage],
        static_assets: list[tuple[Path, str]],
    ) -> None:
        """Emit `[warn]` messages for root-relative links pointing to missing routes or assets."""
        known_routes = {p.route for p in ctx.pages} | {v.route for v in virtual_pages}
        known_assets = {f"/{rel_a}" for _, rel_a in static_assets}
        for p in ctx.pages:
            for val in p.artifacts.values():
                if isinstance(val, str):
                    known_assets.add(val)
                elif isinstance(val, list):
                    known_assets.update(x for x in val if isinstance(x, str))
        for rec in ctx.pages:
            for href in _INTERNAL_HREF_RE.findall(rec.body_html):
                if href.startswith(("//", "/assets/")):
                    continue
                decoded = unquote(href)
                if decoded in known_routes or decoded in known_assets or href in known_routes or href in known_assets:
                    continue
                norm = decoded if decoded.endswith("/") else decoded + "/"
                if norm in known_routes:
                    continue
                ctx.log("warn", f"Broken internal link '{href}' in '{rec.rel_source}'.")

    def _render_outputs(
        self,
        ctx: BuildContext,
        pm: PluginManager,
        virtual_pages: list[VirtualPage],
        static_assets: list[tuple[Path, str]],
        written_rels: set[str],
        prune_orphans: bool,
    ) -> None:
        """Phase 8: reuse cached ThemeBundle, render pages/virtual pages, copy assets, and prune orphans."""
        self.out_dir.mkdir(parents=True, exist_ok=True)
        theme_cfg = self.config.get("theme", {})
        base_path = resolve_base_path(self.config, is_dev=self.is_dev)
        if self.is_dev:
            theme_bundle = load_theme(self.root, self.config, base_path=base_path, auto_reload=True)
        else:
            bundle_key = (
                str(theme_cfg.get("name", "qianmo")),
                str(theme_cfg.get("override_templates", "themes/override/templates")),
                base_path,
                False,
            )
            theme_bundle = self._theme_bundle_cache.get(bundle_key)
            if theme_bundle is None:
                theme_bundle = load_theme(self.root, self.config, base_path=base_path, auto_reload=False)
                self._theme_bundle_cache[bundle_key] = theme_bundle
        renderer = ThemeRenderer(
            self.root,
            self.config,
            is_dev=self.is_dev,
            theme_bundle=theme_bundle,
            tag_routes=ctx.shared_data.get("tag_routes"),
        )
        written_rels.update(renderer.copy_assets(self.out_dir))

        for src_asset, rel_asset in static_assets:
            dst = _ensure_within_out_dir(self.out_dir, self.out_dir / rel_asset)
            dst.parent.mkdir(parents=True, exist_ok=True)
            if not dst.exists() or dst.stat().st_mtime < src_asset.stat().st_mtime:
                shutil.copy2(src_asset, dst)
            written_rels.add(dst.relative_to(self.out_dir).as_posix())

        for rec in ctx.pages:
            ct_spec = ctx.content_types.get(rec.content_type) or ContentTypeSpec(name="doc")
            layout = rec.meta.get("layout")
            template = f"{layout}.html" if layout else ct_spec.template
            slots = pm.collect_slots(ctx, rec)
            out_file = _ensure_within_out_dir(self.out_dir, rec.output_path)
            _write_if_changed(out_file, renderer.render_page(rec, template=template, slots=slots))
            written_rels.add(out_file.relative_to(self.out_dir).as_posix())

        for vp in virtual_pages:
            if vp.output_rel is not None and vp.raw_content is not None:
                out_file = _ensure_within_out_dir(self.out_dir, self.out_dir / vp.output_rel)
                _write_if_changed(out_file, vp.raw_content)
                written_rels.add(out_file.relative_to(self.out_dir).as_posix())
            else:
                raw_out = (
                    (self.out_dir / vp.output_rel)
                    if vp.output_rel is not None
                    else (
                        self.out_dir / "index.html"
                        if vp.route == "/"
                        else self.out_dir / vp.route.strip("/") / "index.html"
                    )
                )
                out_file = _ensure_within_out_dir(self.out_dir, raw_out)
                slots = pm.collect_slots(ctx, vp)
                _write_if_changed(out_file, renderer.render_virtual(vp, slots=slots))
                written_rels.add(out_file.relative_to(self.out_dir).as_posix())

        if prune_orphans:
            _prune_orphans(self.out_dir, self.cache_dir / "site-manifest.json", written_rels)

    def build(
        self,
        compiler_mode: str | None = None,
        jobs: int | None = None,
        no_cache: bool = False,
        clean: bool = False,
        with_drafts: bool | None = None,
        include_local: bool | None = None,
        only_paths: list[str] | None = None,
        changed_only: bool = False,
        since_ref: str | None = None,
        with_search_in_dev: bool = False,
        site_url: str | None = None,
    ) -> BuildStats:
        """Run the full pipeline: stage -> scan -> compile -> artifacts -> plugins -> render -> post."""
        stats = BuildStats()
        self.cache.begin_build()

        # Reload config each build so dev server picks up site.toml edits.
        self.config = load_config(self.root, site_url_override=site_url)
        self.build_cfg = self.config["build"]
        self.content_dir = (self.root / self.build_cfg["content_dir"]).resolve()
        self.out_dir = (self.root / self.build_cfg["out_dir"]).resolve()
        self.cache_dir = (self.root / self.build_cfg["cache_dir"]).resolve()

        if no_cache:
            self.cache.clear()
        is_partial = bool(only_paths or changed_only or since_ref)
        wants_clean = bool(clean or self.build_cfg.get("clean", False))
        if wants_clean and is_partial:
            stats.warnings.append("Skipping --clean during partial build (--only / --changed / --since).")
        elif wants_clean and self.out_dir.is_dir():
            shutil.rmtree(self.out_dir)

        mode = compiler_mode or self.build_cfg.get("compiler_mode", "auto")
        max_workers = jobs or int(self.build_cfg.get("jobs", 0) or 0) or (os.cpu_count() or 2)
        if include_local is not None:
            show_local = bool(include_local)
        elif with_drafts is not None:
            show_local = bool(with_drafts)
        else:
            show_local = bool(self.build_cfg.get("with_drafts", False))
        bundle_threshold = int(self.build_cfg.get("bundle_threshold", 32))
        bundle_batch_size = int(self.build_cfg.get("bundle_batch_size", 24))

        # 1. Load plugins & register packages + content types
        t0 = time.perf_counter()
        pm = PluginManager(self.root, self.config)
        pm.discover_and_setup()
        ctx = BuildContext(
            root=self.root,
            content_dir=self.content_dir,
            out_dir=self.out_dir,
            cache_dir=self.cache_dir,
            config=self.config,
            is_dev=self.is_dev,
            content_types={},
        )
        ctx.with_search_in_dev = with_search_in_dev
        stage_dir = stage_packages(self.root, self.cache_dir, pm.collect_typst_packages(ctx))
        ctx.stage_dir = stage_dir
        ctx.content_types = pm.collect_content_types(ctx)
        stats.timings_ms["stage"] = (time.perf_counter() - t0) * 1000.0

        # 2. Scan content/
        t0 = time.perf_counter()
        extensions: set[str] = {".typ"}
        for ct in ctx.content_types.values():
            extensions.update(e.lower() for e in ct.extensions)

        effective_only = list(only_paths) if only_paths else None
        if changed_only or since_ref:
            changed = git_changed_files(self.root, since=since_ref)
            changed_content = [
                str(p) for p in changed if p.suffix.lower() in extensions and self.content_dir in p.parents
            ]
            if effective_only is None:
                effective_only = changed_content

        if effective_only is not None and len(effective_only) == 0 and (changed_only or since_ref):
            stats.timings_ms["scan"] = (time.perf_counter() - t0) * 1000.0
            return stats

        scan = scan_content(
            self.root,
            self.content_dir,
            extensions=extensions,
            publish_cfg=self.config.get("publish", {}),
            only_paths=effective_only,
        )
        ctx.folder_metas = scan.folder_metas
        stats.total_scanned = len(scan.documents)
        stats.timings_ms["scan"] = (time.perf_counter() - t0) * 1000.0

        # 3. Plugin before_build hooks
        pm.run_before_build(ctx)

        # 4. Cache lookup & compile dirty documents
        t0 = time.perf_counter()
        env_hash = _compute_env_hash(self.config, stage_dir, self.cache)
        svg_env_hash = sha256_text(env_hash + "|slide-svg")
        deck_env_hash = sha256_text(env_hash + "|slide-deck-html")
        base_args = self._base_worker_args(stage_dir)

        records_by_rel, dirty_html, dirty_slides_html, dirty_slides_svg = self._partition_documents(
            scan.documents, pm, ctx, env_hash, svg_env_hash, deck_env_hash, no_cache, stats
        )
        self._compile_dirty(
            records_by_rel,
            dirty_html,
            dirty_slides_html,
            dirty_slides_svg,
            base_args,
            env_hash,
            svg_env_hash,
            deck_env_hash,
            mode,
            max_workers,
            bundle_threshold,
            bundle_batch_size,
            stats,
        )
        stats.timings_ms["compile"] = (time.perf_counter() - t0) * 1000.0

        # 5. Publish filter (3-level local-vs-public cascade) & duplicate route warnings
        publish_cfg = self.config.get("publish", {})
        default_publish = bool(publish_cfg.get("default_publish", True))
        local_only_patterns = load_local_only_patterns(publish_cfg)
        published: list[PageRecord] = []
        for rec in sorted(records_by_rel.values(), key=lambda r: r.rel_source):
            should_build, is_public = _resolve_publish_state(
                rec.rel_source,
                rec.folder_group,
                rec.meta,
                ctx.folder_metas,
                default_publish,
                local_only_patterns,
                show_local,
            )
            if should_build:
                rec.extra["unlisted"] = bool(rec.meta.get("unlisted", False))
                rec.extra["local_only"] = (not is_public) and (rec.meta.get("draft") is not True)
                published.append(rec)
            else:
                stats.skipped_unpublished += 1
        ctx.pages = published
        stats.total_published = len(published)

        seen_routes: dict[str, str] = {}
        for rec in published:
            if rec.route in seen_routes:
                ctx.log("warn", f"Duplicate route '{rec.route}': '{seen_routes[rec.route]}' overridden by '{rec.rel_source}'.")
            seen_routes[rec.route] = rec.rel_source

        visible_assets = (
            scan.static_assets
            if show_local
            else [
                (src_asset, rel_asset)
                for src_asset, rel_asset in scan.static_assets
                if _resolve_publish_state(
                    rel_asset,
                    rel_asset.rsplit("/", 1)[0] if "/" in rel_asset else "",
                    {},
                    ctx.folder_metas,
                    default_publish,
                    local_only_patterns,
                    include_local=False,
                )[0]
            ]
        )

        # 6. Copy slide assets, optional PNG covers & opt-in downloadable PDFs
        t0 = time.perf_counter()
        written_rels = self._copy_page_artifacts(
            published, ctx.folder_metas, env_hash, base_args, no_cache, max_workers, stats
        )
        stats.timings_ms["artifacts"] = (time.perf_counter() - t0) * 1000.0

        # 7. Plugins, builtin pages, and link audit
        t0 = time.perf_counter()
        pm.run_transform_pages(ctx)
        virtual_pages = pm.run_generate_pages(ctx)
        self._synthesize_builtin_pages(ctx, virtual_pages)
        self._audit_internal_links(ctx, virtual_pages, visible_assets)
        stats.timings_ms["plugins"] = (time.perf_counter() - t0) * 1000.0

        # 8. Theme rendering + static assets + orphan pruning
        t0 = time.perf_counter()
        self._render_outputs(ctx, pm, virtual_pages, visible_assets, written_rels, prune_orphans=effective_only is None)
        stats.timings_ms["render"] = (time.perf_counter() - t0) * 1000.0

        # 9. post_build hooks + persist manifest
        t0 = time.perf_counter()
        pm.run_post_build(ctx)
        self.cache.save()
        stats.timings_ms["post"] = (time.perf_counter() - t0) * 1000.0
        stats.warnings.extend(msg for lvl, msg in ctx.logs if lvl == "warn")
        stats.errors.extend(msg for lvl, msg in ctx.logs if lvl == "error")
        return stats
