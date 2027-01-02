"""Plugin discovery (builtins, entry_points, local plugins/) and lifecycle dispatch."""

from __future__ import annotations

import importlib
import importlib.metadata
import importlib.util
import sys
from dataclasses import replace
from pathlib import Path
from typing import Any

from cianel.config import is_plugin_enabled
from cianel.models import (
    ContentTypeSpec,
    PageRecord,
    PipelineSpec,
    SlotInjection,
    TypstPackageMount,
    VirtualPage,
)
from cianel.plugins.protocol import SiteContext, CianelPlugin

BUILTIN_MODULES: tuple[tuple[str, str], ...] = (
    ("docs", "cianel.plugins.builtins.docs"),
    ("slides", "cianel.plugins.builtins.slides"),
    ("archive", "cianel.plugins.builtins.archive"),
    ("tags", "cianel.plugins.builtins.tags"),
    ("search", "cianel.plugins.builtins.search"),
    ("backlinks", "cianel.plugins.builtins.backlinks"),
    ("comments", "cianel.plugins.builtins.comments"),
)


def _instantiate_from_module(mod: Any, plugin_cfg: dict[str, Any]) -> CianelPlugin | None:
    plugin: CianelPlugin | None = None
    if hasattr(mod, "create_plugin") and callable(mod.create_plugin):
        cand = mod.create_plugin(plugin_cfg)
        if isinstance(cand, CianelPlugin):
            plugin = cand
    elif hasattr(mod, "plugin") and isinstance(mod.plugin, CianelPlugin):
        plugin = mod.plugin
    if plugin is not None:
        plugin.setup(plugin_cfg)
    return plugin


def _load_file_module(py_file: Path, module_name: str) -> Any:
    spec = importlib.util.spec_from_file_location(module_name, py_file)
    if spec is None or spec.loader is None:
        return None
    mod = importlib.util.module_from_spec(spec)
    sys.modules[module_name] = mod
    spec.loader.exec_module(mod)
    return mod


class PluginManager:
    """Discovers, orders, and runs cianel plugins plus declarative [types.*] specs."""

    def __init__(self, root: Path, config: dict[str, Any]) -> None:
        self.root = root
        self.config = config
        self.plugins: list[CianelPlugin] = []

    def discover_and_setup(self) -> None:
        plugins_cfg: dict[str, Any] = self.config.get("plugins", {})
        loaded: list[CianelPlugin] = []

        # 1. Built-in plugins
        for name, mod_path in BUILTIN_MODULES:
            default_enabled = name != "comments"
            if not is_plugin_enabled(self.config, name, default=default_enabled):
                continue
            mod = importlib.import_module(mod_path)
            p_cfg = plugins_cfg.get(name, {}) if isinstance(plugins_cfg.get(name), dict) else {}
            inst = _instantiate_from_module(mod, p_cfg)
            if inst is not None:
                loaded.append(inst)

        # 2. Entry-point plugins from third-party packages
        try:
            eps = importlib.metadata.entry_points(group="cianel.plugins")
        except Exception:
            eps = []
        for ep in eps:
            if not is_plugin_enabled(self.config, ep.name, default=True):
                continue
            try:
                obj = ep.load()
                p_cfg = plugins_cfg.get(ep.name, {}) if isinstance(plugins_cfg.get(ep.name), dict) else {}
                if isinstance(obj, type) and issubclass(obj, CianelPlugin):
                    inst = obj()
                    inst.setup(p_cfg)
                    loaded.append(inst)
                elif isinstance(obj, CianelPlugin):
                    obj.setup(p_cfg)
                    loaded.append(obj)
                elif callable(obj):
                    inst = obj(p_cfg)
                    if isinstance(inst, CianelPlugin):
                        inst.setup(p_cfg)
                        loaded.append(inst)
            except Exception as exc:
                print(f"[cianel] warn: failed to load entry-point plugin '{ep.name}': {exc}", file=sys.stderr)
                continue

        # 3. Project-local plugins/ directory
        local_dir = self.root / "plugins"
        if local_dir.is_dir():
            for entry in sorted(local_dir.iterdir()):
                py_file: Path | None = None
                p_name = entry.stem
                if entry.is_file() and entry.suffix == ".py" and not entry.name.startswith("_"):
                    py_file = entry
                elif entry.is_dir() and (entry / "plugin.py").is_file():
                    py_file = entry / "plugin.py"
                    p_name = entry.name
                if py_file is None:
                    continue
                if not is_plugin_enabled(self.config, p_name, default=True):
                    continue
                mod_name = f"cianel_local_plugin_{p_name}"
                mod = _load_file_module(py_file, mod_name)
                if mod is None:
                    continue
                p_cfg = plugins_cfg.get(p_name, {}) if isinstance(plugins_cfg.get(p_name), dict) else {}
                inst = _instantiate_from_module(mod, p_cfg)
                if inst is not None:
                    loaded.append(inst)

        loaded.sort(key=lambda p: (p.priority, p.name))
        self.plugins = loaded

    def collect_typst_packages(self, ctx: SiteContext) -> list[TypstPackageMount]:
        mounts: list[TypstPackageMount] = []
        for p in self.plugins:
            mounts.extend(p.register_typst_packages(ctx))
        return mounts

    def collect_content_types(self, ctx: SiteContext) -> dict[str, ContentTypeSpec]:
        types: dict[str, ContentTypeSpec] = {}
        for p in self.plugins:
            for spec in p.register_content_types(ctx):
                types[spec.name] = spec

        # Always guarantee default 'doc' exists even if user disabled docs plugin.
        types.setdefault("doc", ContentTypeSpec(name="doc", template="doc.html"))

        # Declarative custom content types from site.toml [types.<name>]
        for t_name, t_cfg in self.config.get("types", {}).items():
            if not isinstance(t_cfg, dict):
                continue
            existing = types.get(t_name)
            if existing is not None:
                pipe = replace(
                    existing.pipeline,
                    name=str(t_cfg["pipeline"]) if "pipeline" in t_cfg else existing.pipeline.name,
                    mode=t_cfg["mode"] if "mode" in t_cfg else existing.pipeline.mode,
                    emit_cover=bool(t_cfg["emit_cover"]) if "emit_cover" in t_cfg else existing.pipeline.emit_cover,
                )
                if "extensions" in t_cfg:
                    exts = tuple(str(e) if str(e).startswith(".") else f".{e}" for e in t_cfg["extensions"])
                else:
                    exts = existing.extensions
                types[t_name] = replace(
                    existing,
                    extensions=exts,
                    pipeline=pipe,
                    template=str(t_cfg["template"]) if "template" in t_cfg else existing.template,
                    index_in_archive=bool(t_cfg["index_in_archive"]) if "index_in_archive" in t_cfg else existing.index_in_archive,
                    index_in_tags=bool(t_cfg["index_in_tags"]) if "index_in_tags" in t_cfg else existing.index_in_tags,
                    index_in_search=bool(t_cfg["index_in_search"]) if "index_in_search" in t_cfg else existing.index_in_search,
                    index_in_feeds=bool(t_cfg["index_in_feeds"]) if "index_in_feeds" in t_cfg else existing.index_in_feeds,
                    typst_pkg=t_cfg["typst_pkg"] if "typst_pkg" in t_cfg else existing.typst_pkg,
                )
            else:
                exts_raw = t_cfg.get("extensions", [".typ"])
                exts = tuple(str(e) if str(e).startswith(".") else f".{e}" for e in exts_raw)
                pipe = PipelineSpec(
                    name=str(t_cfg.get("pipeline", t_name)),
                    mode=t_cfg.get("mode", "html"),
                    emit_cover=bool(t_cfg.get("emit_cover", False)),
                )
                types[t_name] = ContentTypeSpec(
                    name=t_name,
                    extensions=exts,
                    pipeline=pipe,
                    template=str(t_cfg.get("template", "doc.html")),
                    index_in_archive=bool(t_cfg.get("index_in_archive", True)),
                    index_in_tags=bool(t_cfg.get("index_in_tags", True)),
                    index_in_search=bool(t_cfg.get("index_in_search", True)),
                    index_in_feeds=bool(t_cfg.get("index_in_feeds", True)),
                    typst_pkg=t_cfg.get("typst_pkg"),
                )
        return types

    def resolve_pipeline(
        self,
        ctx: SiteContext,
        source: Path,
        rel_source: str,
        content_type: str,
    ) -> PipelineSpec | None:
        for p in self.plugins:
            spec = p.resolve_pipeline(ctx, source, rel_source, content_type)
            if spec is not None:
                return spec
        return None

    def run_before_build(self, ctx: SiteContext) -> None:
        for p in self.plugins:
            p.before_build(ctx)

    def run_transform_pages(self, ctx: SiteContext) -> None:
        for idx, page in enumerate(ctx.pages):
            cur = page
            for p in self.plugins:
                cur = p.transform_page(ctx, cur)
            ctx.pages[idx] = cur

    def run_generate_pages(self, ctx: SiteContext) -> list[VirtualPage]:
        out: list[VirtualPage] = []
        for p in self.plugins:
            out.extend(p.generate_pages(ctx))
        return out

    def collect_slots(self, ctx: SiteContext, page: PageRecord | VirtualPage) -> dict[str, list[str]]:
        buckets: dict[str, list[SlotInjection]] = {}
        page_type = page.content_type
        for p in self.plugins:
            for inj in p.inject_slots(ctx, page):
                if inj.when_types and page_type not in inj.when_types:
                    continue
                buckets.setdefault(inj.slot, []).append(inj)
        rendered: dict[str, list[str]] = {}
        for slot, items in buckets.items():
            items.sort(key=lambda i: i.priority)
            rendered[slot] = [i.html for i in items]
        return rendered

    def run_post_build(self, ctx: SiteContext) -> None:
        for p in self.plugins:
            p.post_build(ctx)
