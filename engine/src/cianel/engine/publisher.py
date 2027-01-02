"""Selective publish workflow: validate build -> collect --deps -> precise git commit."""

from __future__ import annotations

import re
import subprocess
from pathlib import Path
from typing import Any

from cianel.config import load_config
from cianel.engine.builder import SiteBuilder


def _mark_file_published(path: Path) -> bool:
    """Update draft: true -> draft: false or inject publish: true inside a Typst doc header."""
    text = path.read_text(encoding="utf-8")
    updated = text
    if re.search(r"\bdraft\s*:\s*true\b", updated):
        updated = re.sub(r"\bdraft\s*:\s*true\b", "draft: false", updated)
    if re.search(r"\bpublish\s*:\s*false\b", updated):
        updated = re.sub(r"\bpublish\s*:\s*false\b", "publish: true", updated)
    elif not re.search(r"\bpublish\s*:\s*true\b", updated):
        # Insert publish: true right after `.with(` of doc/post/note/paper/slide-meta
        updated = re.sub(
            r"(#(?:show:\s*(?:doc|post|note|paper|page)\.with|slide-meta)\s*\()",
            r"\1\n  publish: true,",
            updated,
            count=1,
        )
    if updated != text:
        path.write_text(updated, encoding="utf-8")
        return True
    return False


def publish_paths(
    root: Path,
    raw_paths: list[str],
    message: str | None = None,
    mark_published: bool = False,
    push: bool = False,
    dry_run: bool = False,
) -> dict[str, Any]:
    """Compile-verify target paths, gather repo-local --deps, and commit only those files."""
    root = root.resolve()
    config = load_config(root)
    content_dir = (root / config["build"]["content_dir"]).resolve()
    cache_dir = (root / config["build"]["cache_dir"]).resolve()

    resolved_targets: list[Path] = []
    for raw in raw_paths:
        p = Path(raw)
        if not p.is_absolute():
            p = (root / p).resolve()
        else:
            p = p.resolve()
        if not p.is_relative_to(root):
            raise ValueError(f"Path is outside repository root: {raw}")
        if not p.exists():
            raise FileNotFoundError(f"Path not found: {raw}")
        if p.is_dir():
            for f in sorted(f.resolve() for f in p.rglob("*.typ")):
                if not f.is_relative_to(root):
                    raise ValueError(f"Path resolves outside repository root: {f}")
                resolved_targets.append(f)
        else:
            resolved_targets.append(p)

    if not resolved_targets:
        raise ValueError("No target .typ documents found to publish.")

    marked: list[str] = []
    if mark_published and not dry_run:
        for t in resolved_targets:
            if t.suffix.lower() == ".typ" and _mark_file_published(t):
                marked.append(t.relative_to(root).as_posix())

    # Run targeted incremental build with parallel mode so Typst records exact per-document --deps
    builder = SiteBuilder(root, is_dev=False)
    stats = builder.build(
        compiler_mode="parallel",
        only_paths=[str(p) for p in resolved_targets],
        with_drafts=dry_run and mark_published,
    )
    if stats.errors:
        return {
            "ok": False,
            "errors": stats.errors,
            "files": [],
            "committed": False,
        }

    # Collect target files + every repo-local dependency recorded by Typst --deps
    to_stage: set[Path] = set()
    for t in resolved_targets:
        to_stage.add(t)
        parent_meta = t.parent / "_meta.toml"
        if parent_meta.is_file():
            to_stage.add(parent_meta.resolve())
        try:
            rel_content = t.relative_to(content_dir).as_posix()
        except ValueError:
            continue
        entry = builder.cache.entries.get(rel_content)
        if not entry:
            continue
        for dep_str in entry.get("deps", {}).keys():
            dp = Path(dep_str).resolve()
            if not dp.is_file():
                continue
            # Exclude cache internals and anything outside the repo root
            if cache_dir in dp.parents or dp == cache_dir:
                continue
            if root in dp.parents:
                to_stage.add(dp)

    rel_files = sorted(p.relative_to(root).as_posix() for p in to_stage)
    commit_msg = message or f"publish: {', '.join(Path(f).stem for f in rel_files[:3])}"

    if dry_run:
        return {
            "ok": True,
            "dry_run": True,
            "files": rel_files,
            "marked": marked,
            "message": commit_msg,
            "committed": False,
        }

    subprocess.run(["git", "-C", str(root), "add", "--", *rel_files], check=True)
    # Only commit if the target files themselves have staged changes
    diff_proc = subprocess.run(["git", "-C", str(root), "diff", "--cached", "--quiet", "--", *rel_files])
    committed = False
    if diff_proc.returncode != 0:
        subprocess.run(["git", "-C", str(root), "commit", "-m", commit_msg, "--", *rel_files], check=True)
        committed = True
    if push:
        subprocess.run(["git", "-C", str(root), "push"], check=True)

    return {
        "ok": True,
        "dry_run": False,
        "files": rel_files,
        "marked": marked,
        "message": commit_msg,
        "committed": committed,
        "pushed": push,
    }
