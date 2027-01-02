"""Theme discovery, declarative inheritance (`extends`), filters, and Jinja2 ChoiceLoader."""

from __future__ import annotations

import tomllib
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any
from urllib.parse import urlsplit, urlunsplit

from jinja2 import ChoiceLoader, Environment, FileSystemLoader, select_autoescape

from cianel.engine.html_post import build_toc_tree
from cianel.text import encode_url_path, tag_to_slug


@dataclass
class ThemeBundle:
    """Resolved theme inheritance chain, Jinja2 environment, and declared assets."""

    env: Environment
    dirs: list[Path]  # child-first: [active_theme_dir, parent_dir, ...]
    styles: list[str] = field(default_factory=list)
    scripts: list[str] = field(default_factory=list)
    meta: dict[str, Any] = field(default_factory=dict)


def bundled_themes_dir() -> Path:
    return Path(__file__).resolve().parent.parent / "themes"


def resolve_theme_dir(root: Path, theme_name: str) -> Path:
    local_theme = root / "themes" / theme_name
    if local_theme.is_dir() and (
        (local_theme / "templates").is_dir() or (local_theme / "theme.toml").is_file()
    ):
        return local_theme
    builtin_theme = bundled_themes_dir() / theme_name
    if builtin_theme.is_dir():
        return builtin_theme
    raise FileNotFoundError(f"Theme '{theme_name}' not found in {root / 'themes'} or built-in themes.")


def _read_theme_manifest(theme_dir: Path) -> dict[str, Any]:
    manifest = theme_dir / "theme.toml"
    if not manifest.is_file():
        return {}
    with manifest.open("rb") as fh:
        data = tomllib.load(fh)
    return data if isinstance(data, dict) else {}


def _resolve_theme_chain(root: Path, theme_name: str) -> tuple[list[Path], dict[str, Any]]:
    """Resolve `extends` chain child-first with cycle protection."""
    dirs: list[Path] = []
    manifests: list[dict[str, Any]] = []
    seen: set[str] = set()
    cur_name: str | None = theme_name

    while cur_name:
        if cur_name in seen:
            raise ValueError(f"Circular theme inheritance detected involving '{cur_name}'.")
        seen.add(cur_name)
        tdir = resolve_theme_dir(root, cur_name)
        meta = _read_theme_manifest(tdir)
        dirs.append(tdir)
        manifests.append(meta)
        parent = meta.get("extends")
        cur_name = str(parent).strip() if parent else None

    merged: dict[str, Any] = {}
    for m in reversed(manifests):
        merged.update(m)
    return dirs, merged


def prefix_url(value: Any, base_path: str = "") -> str:
    """Prepend base_path to root-relative URLs and percent-encode non-ASCII path segments safely."""
    url = str(value or "")
    if not url or not url.startswith("/") or url.startswith("//"):
        return url
    if base_path and url != base_path and not url.startswith(base_path + "/"):
        url = f"{base_path}{url}"
    parts = urlsplit(url)
    safe_path = encode_url_path(parts.path)
    return urlunsplit((parts.scheme, parts.netloc, safe_path, parts.query, parts.fragment))


def load_theme(
    root: Path,
    config: dict[str, Any],
    base_path: str = "",
    auto_reload: bool = False,
) -> ThemeBundle:
    """Resolve theme inheritance, build ChoiceLoader, and collect declared styles/scripts."""
    theme_cfg = config.get("theme", {})
    theme_name = str(theme_cfg.get("name", "qianmo"))
    dirs, meta = _resolve_theme_chain(root, theme_name)
    loaders: list[FileSystemLoader] = []

    override_tpl_rel = theme_cfg.get("override_templates", "themes/override/templates")
    if override_tpl_rel:
        override_tpl_dir = root / override_tpl_rel
        if override_tpl_dir.is_dir():
            loaders.append(FileSystemLoader(str(override_tpl_dir)))

    for tdir in dirs:
        tpl_dir = tdir / "templates"
        if tpl_dir.is_dir():
            loaders.append(FileSystemLoader(str(tpl_dir)))

    env = Environment(
        loader=ChoiceLoader(loaders),
        autoescape=select_autoescape(["html", "xml"]),
        auto_reload=auto_reload,
        trim_blocks=True,
        lstrip_blocks=True,
    )
    env.filters["tag_slug"] = tag_to_slug
    env.filters["toc_tree"] = build_toc_tree
    env.filters["url"] = lambda v: prefix_url(v, base_path)

    styles = [str(s) for s in (meta.get("styles") or []) if str(s).strip()]
    scripts = [str(s) for s in (meta.get("scripts") or []) if str(s).strip()]
    return ThemeBundle(env=env, dirs=dirs, styles=styles, scripts=scripts, meta=meta)
