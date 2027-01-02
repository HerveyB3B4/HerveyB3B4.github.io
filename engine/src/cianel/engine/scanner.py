"""Content scanning, .cianelignore filtering, _meta.toml loading, and git change detection."""

from __future__ import annotations

import fnmatch
import os
import subprocess
import tomllib
from dataclasses import dataclass, field
from pathlib import Path, PurePosixPath
from typing import Any

from cianel.models import FolderMeta


@dataclass
class ScannedFile:
    source: Path
    rel_source: str  # posix relative to content_dir
    ext: str
    folder_group: str  # posix relative dir ("" for root)
    route: str


@dataclass
class ScanResult:
    documents: list[ScannedFile] = field(default_factory=list)
    static_assets: list[tuple[Path, str]] = field(default_factory=list)
    folder_metas: dict[str, FolderMeta] = field(default_factory=dict)


def _normalize_glob(pattern: str) -> str:
    p = pattern.strip().replace("\\", "/")
    if p.endswith("/"):
        p = p + "**"
    if p.startswith("./"):
        p = p[2:]
    if p.startswith("/"):
        p = p[1:]
    return p


def load_ignore_patterns(root: Path, publish_cfg: dict[str, Any]) -> tuple[list[str], list[str]]:
    """Return (include_patterns, exclude_patterns) merged from site.toml and .cianelignore."""
    includes = [_normalize_glob(x) for x in publish_cfg.get("include", []) if str(x).strip()]
    excludes = [_normalize_glob(x) for x in publish_cfg.get("exclude", []) if str(x).strip()]

    ignore_name = publish_cfg.get("ignore_file", ".cianelignore")
    ignore_path = root / ignore_name
    if ignore_path.is_file():
        for raw_line in ignore_path.read_text(encoding="utf-8").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("!"):
                includes.append(_normalize_glob(line[1:]))
            else:
                excludes.append(_normalize_glob(line))

    return includes, excludes


def load_local_only_patterns(publish_cfg: dict[str, Any]) -> list[str]:
    """Return normalized glob patterns for content kept local-only (visible in dev, omitted in prod)."""
    return [_normalize_glob(x) for x in publish_cfg.get("local_only", []) if str(x).strip()]


def matches_any(rel_posix: str, patterns: list[str]) -> bool:
    pure = PurePosixPath(rel_posix)
    for pat in patterns:
        if fnmatch.fnmatch(rel_posix, pat) or pure.match(pat):
            return True
        if pat.startswith("**/") and fnmatch.fnmatch(rel_posix, pat[3:]):
            return True
        if pat.endswith("/**") and (rel_posix == pat[:-3] or rel_posix.startswith(pat[:-2])):
            return True
    return False


def _clean_override_segments(raw: str) -> list[str]:
    parts: list[str] = []
    for seg in raw.replace("\\", "/").split("/"):
        if seg == "" or seg == ".":
            continue
        if seg == "..":
            raise ValueError(f"Unsafe '..' path segment in route/slug override: {raw!r}")
        parts.append(seg)
    return parts


def compute_route(rel_posix: str, slug_override: str | None = None, route_override: str | None = None) -> str:
    """Compute a clean trailing-slash URL route for a content file."""
    if route_override:
        parts = _clean_override_segments(route_override)
        return "/" if not parts else "/" + "/".join(parts) + "/"

    pure = PurePosixPath(rel_posix)
    parent = "" if str(pure.parent) == "." else pure.parent.as_posix()
    if slug_override:
        slug_parts = _clean_override_segments(slug_override)
        stem = "/".join(slug_parts) if slug_parts else pure.stem
    else:
        stem = pure.stem

    if not slug_override and stem.lower() == "index":
        return "/" if not parent else f"/{parent}/"

    if parent:
        return f"/{parent}/{stem}/"
    return f"/{stem}/"


def _load_folder_meta(folder: Path) -> FolderMeta | None:
    meta_file = folder / "_meta.toml"
    if not meta_file.is_file():
        return None
    try:
        data = tomllib.loads(meta_file.read_text(encoding="utf-8"))
    except (OSError, tomllib.TOMLDecodeError):
        return None
    return FolderMeta(
        title=data.get("title"),
        description=data.get("description"),
        order=data.get("order"),
        auto_tree=data.get("auto_tree"),
        tree_root=bool(data.get("tree_root", False)),
        collapsed=bool(data.get("collapsed", False)),
        generate_index=bool(data.get("generate_index", True)),
        publish=bool(data["publish"]) if "publish" in data and data["publish"] is not None else None,
        pdf=bool(data["pdf"]) if "pdf" in data and data["pdf"] is not None else None,
    )


def scan_content(
    root: Path,
    content_dir: Path,
    extensions: set[str],
    publish_cfg: dict[str, Any],
    only_paths: list[str] | None = None,
) -> ScanResult:
    """Walk content_dir and collect compilable documents, folder metadata, and static assets."""
    result = ScanResult()
    if not content_dir.is_dir():
        return result

    includes, excludes = load_ignore_patterns(root, publish_cfg)
    only_resolved: list[Path] = []
    if only_paths:
        for raw in only_paths:
            cand = Path(raw)
            if not cand.is_absolute():
                cand = (root / cand).resolve()
            else:
                cand = cand.resolve()
            only_resolved.append(cand)

    def _in_only(path: Path) -> bool:
        if not only_resolved:
            return True
        for target in only_resolved:
            if path == target or target in path.parents:
                return True
        return False

    def _walk(cur_dir: Path, folder_rel: str) -> None:
        with os.scandir(cur_dir) as it:
            entries = sorted(it, key=lambda e: e.name)
        for entry in entries:
            name = entry.name
            if name.startswith("."):
                continue
            rel_posix = f"{folder_rel}/{name}" if folder_rel else name
            if entry.is_dir(follow_symlinks=True):
                if matches_any(rel_posix + "/", excludes) and not matches_any(rel_posix + "/", includes):
                    continue
                _walk(Path(entry.path), rel_posix)
                continue
            if not entry.is_file(follow_symlinks=True):
                continue

            if name == "_meta.toml":
                fm = _load_folder_meta(Path(entry.path).parent)
                if fm is not None:
                    result.folder_metas[folder_rel] = fm
                continue

            if matches_any(rel_posix, excludes) and not matches_any(rel_posix, includes):
                continue

            dot = name.rfind(".")
            ext = name[dot:].lower() if dot >= 0 else ""
            if ext in extensions:
                path = Path(entry.path)
                if not _in_only(path):
                    continue
                result.documents.append(
                    ScannedFile(
                        source=path,
                        rel_source=rel_posix,
                        ext=ext,
                        folder_group=folder_rel,
                        route=compute_route(rel_posix),
                    )
                )
            else:
                result.static_assets.append((Path(entry.path), rel_posix))

    _walk(content_dir, "")
    return result


def git_changed_files(root: Path, since: str | None = None) -> set[Path]:
    """Return paths modified in git working tree or relative to `since` ref."""
    if since is not None and since.startswith("-"):
        raise ValueError(f"Invalid git ref starting with '-': {since!r}")
    changed: set[Path] = set()
    cmds = []
    if since:
        cmds.append(["git", "-C", str(root), "diff", "--name-only", "-z", since, "HEAD"])
    else:
        cmds.append(["git", "-C", str(root), "diff", "--name-only", "-z", "HEAD"])
        cmds.append(["git", "-C", str(root), "ls-files", "--others", "--exclude-standard", "-z"])

    for cmd in cmds:
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if proc.returncode != 0:
            if since:
                detail = (proc.stderr or proc.stdout).strip() or f"exit {proc.returncode}"
                raise RuntimeError(f"git diff --name-only failed for '{since}': {detail}")
            continue
        for entry in proc.stdout.split("\0"):
            if entry:
                changed.add((root / entry).resolve())
    return changed
