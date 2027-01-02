"""Unified Typst package stage (NTFS Junction / symlink / copy fallback) and local package sync."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from pathlib import Path
from typing import Any

from cianel.models import TypstPackageMount


def default_os_local_packages_dir() -> Path | None:
    """Return the platform's default Typst local packages parent directory if it exists."""
    if os.name == "nt":
        appdata = os.environ.get("APPDATA")
        base = Path(appdata) / "typst" / "packages" if appdata else None
    elif os.uname().sysname == "Darwin":
        base = Path.home() / "Library" / "Application Support" / "typst" / "packages"
    else:
        xdg = os.environ.get("XDG_DATA_HOME")
        base = (Path(xdg) if xdg else Path.home() / ".local" / "share") / "typst" / "packages"
    return base if base and base.is_dir() else None


def is_link_or_junction(path: Path) -> bool:
    """Check whether path is a symlink or a Windows NTFS junction."""
    if path.is_symlink():
        return True
    isjunction = getattr(os.path, "isjunction", None)
    if callable(isjunction):
        try:
            return bool(isjunction(path))
        except OSError:
            return False
    return False


def safe_remove_entry(path: Path) -> None:
    """Remove a directory link/junction without touching its target, or remove a regular copy."""
    if not path.exists() and not is_link_or_junction(path):
        return
    if is_link_or_junction(path):
        try:
            os.rmdir(path)
        except OSError:
            path.unlink(missing_ok=True)
    elif path.is_dir():
        shutil.rmtree(path)
    else:
        path.unlink(missing_ok=True)


def _link_dir(src: Path, dst: Path) -> None:
    """Link src directory to dst using symlink, NTFS junction (Windows), or copy fallback."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists() or is_link_or_junction(dst):
        safe_remove_entry(dst)

    src_resolved = src.resolve()
    try:
        os.symlink(src_resolved, dst, target_is_directory=True)
        return
    except OSError:
        pass

    if os.name == "nt":
        proc = subprocess.run(
            ["cmd", "/c", "mklink", "/J", str(dst), str(src_resolved)],
            capture_output=True,
            text=True,
        )
        if proc.returncode == 0 and dst.exists():
            return

    shutil.copytree(src_resolved, dst)


def _dir_signature(path: Path) -> str:
    """Compute a lightweight (file_count, max_mtime_ns) signature for copy-fallback freshness."""
    count = 0
    max_mtime_ns = 0
    for p in path.rglob("*"):
        if p.is_file():
            try:
                st = p.stat()
            except OSError:
                continue
            count += 1
            if st.st_mtime_ns > max_mtime_ns:
                max_mtime_ns = st.st_mtime_ns
    return f"{count}:{max_mtime_ns}"


def _entry_manifest_value(src_str: str, dst: Path) -> str:
    if is_link_or_junction(dst):
        return src_str
    return f"{src_str}#sig={_dir_signature(Path(src_str))}"


def _discover_package_dirs(base: Path) -> list[TypstPackageMount]:
    """Scan a Typst package root structured as <namespace>/<name>/<version>/typst.toml."""
    mounts: list[TypstPackageMount] = []
    if not base.is_dir():
        return mounts
    for ns_dir in sorted(p for p in base.iterdir() if p.is_dir() and not p.name.startswith(".")):
        for name_dir in sorted(p for p in ns_dir.iterdir() if p.is_dir()):
            for ver_dir in sorted(p for p in name_dir.iterdir() if p.is_dir()):
                if (ver_dir / "typst.toml").is_file():
                    mounts.append(
                        TypstPackageMount(
                            namespace=ns_dir.name,
                            name=name_dir.name,
                            version=ver_dir.name,
                            path=ver_dir,
                        )
                    )
    return mounts


def bundled_typst_pkgs_dir() -> Path:
    """Return the path to cianel's built-in typst_pkgs directory."""
    return Path(__file__).resolve().parent.parent / "typst_pkgs"


def stage_packages(
    root: Path,
    cache_dir: Path,
    plugin_mounts: list[TypstPackageMount] | None = None,
    include_os_local: bool = True,
) -> Path:
    """Assemble the unified --package-path stage directory with deterministic priority.

    Priority (low -> high):
      1. OS default local typst packages
      2. cianel built-in @cianel/* packages
      3. Plugin-provided @cianel-plugin/* (or custom) mounts
      4. Fetched [[typst.local_packages]] in <cache_dir>/fetched-packages/
      5. Project-local <root>/packages/
    """
    stage_dir = cache_dir / "packages"
    manifest_file = stage_dir / ".stage-manifest.json"
    ordered: dict[tuple[str, str, str], Path] = {}

    if include_os_local:
        os_dir = default_os_local_packages_dir()
        if os_dir is not None:
            for m in _discover_package_dirs(os_dir):
                ordered[(m.namespace, m.name, m.version)] = m.path

    for m in _discover_package_dirs(bundled_typst_pkgs_dir()):
        ordered[(m.namespace, m.name, m.version)] = m.path

    for m in plugin_mounts or []:
        if m.path.is_dir() and (m.path / "typst.toml").is_file():
            ordered[(m.namespace, m.name, m.version)] = m.path

    for m in _discover_package_dirs(cache_dir / "fetched-packages"):
        ordered[(m.namespace, m.name, m.version)] = m.path

    for m in _discover_package_dirs(root / "packages"):
        ordered[(m.namespace, m.name, m.version)] = m.path

    desired = {f"{ns}/{name}/{ver}": str(src.resolve()) for (ns, name, ver), src in ordered.items()}
    previous: dict[str, str] = {}
    if manifest_file.is_file():
        try:
            loaded = json.loads(manifest_file.read_text(encoding="utf-8"))
            if isinstance(loaded, dict):
                previous = {str(k): str(v) for k, v in loaded.items()}
        except (OSError, json.JSONDecodeError):
            previous = {}

    def _entry_present(rel_key: str) -> bool:
        p = stage_dir / rel_key
        return is_link_or_junction(p) or (p.is_dir() and (p / "typst.toml").is_file())

    def _entry_fresh(rel_key: str, src_str: str) -> bool:
        if not _entry_present(rel_key):
            return False
        prev_val = previous.get(rel_key)
        if prev_val is None:
            return False
        dst = stage_dir / rel_key
        if is_link_or_junction(dst):
            return prev_val == src_str
        return prev_val == _entry_manifest_value(src_str, dst)

    if set(previous.keys()) == set(desired.keys()) and all(
        _entry_fresh(k, v) for k, v in desired.items()
    ):
        return stage_dir

    stage_dir.mkdir(parents=True, exist_ok=True)
    # Remove stale or changed entries safely (never deleting link targets).
    for rel_key in set(previous.keys()) - set(desired.keys()):
        target = stage_dir / rel_key
        safe_remove_entry(target)
        parent = target.parent
        while parent != stage_dir and parent.is_dir():
            try:
                parent.rmdir()
            except OSError:
                break
            parent = parent.parent

    # Also clean untracked leftover folders when no manifest existed yet.
    if not previous and stage_dir.is_dir():
        for ns_dir in list(stage_dir.iterdir()):
            if ns_dir.name == ".stage-manifest.json":
                continue
            if is_link_or_junction(ns_dir) or ns_dir.is_file():
                safe_remove_entry(ns_dir)
                continue
            for name_dir in list(ns_dir.iterdir()):
                if is_link_or_junction(name_dir) or name_dir.is_file():
                    safe_remove_entry(name_dir)
                    continue
                for ver_dir in list(name_dir.iterdir()):
                    rel_k = f"{ns_dir.name}/{name_dir.name}/{ver_dir.name}"
                    if rel_k not in desired:
                        safe_remove_entry(ver_dir)
                if not any(name_dir.iterdir()):
                    name_dir.rmdir()
            if not any(ns_dir.iterdir()):
                ns_dir.rmdir()

    new_manifest: dict[str, str] = {}
    for rel_key, src_str in desired.items():
        dst = stage_dir / rel_key
        if _entry_fresh(rel_key, src_str):
            new_manifest[rel_key] = previous[rel_key]
            continue
        _link_dir(Path(src_str), dst)
        new_manifest[rel_key] = _entry_manifest_value(src_str, dst)

    manifest_file.write_text(json.dumps(new_manifest, separators=(",", ":")), encoding="utf-8")
    return stage_dir


def list_staged_packages(stage_dir: Path) -> list[str]:
    """Return human-readable identifiers for every package currently mounted."""
    return [f"@{m.namespace}/{m.name}:{m.version}" for m in _discover_package_dirs(stage_dir)]


def sync_local_packages(
    cache_dir: Path,
    specs: list[dict[str, Any]],
    update: bool = False,
    dry_run: bool = False,
) -> list[str]:
    """Clone or update non-Universe local Typst packages declared in [[typst.local_packages]]."""
    fetched_root = cache_dir / "fetched-packages"
    actions: list[str] = []

    for spec in specs:
        ns = str(spec.get("namespace", "local"))
        name = str(spec["name"])
        version = str(spec["version"])
        for field_name, val in (("namespace", ns), ("name", name), ("version", version)):
            if not val or "/" in val or "\\" in val or ".." in val:
                raise ValueError(f"Invalid package {field_name}: {val!r}")
        git_url = str(spec["git"])
        ref = str(spec.get("ref", "main"))
        target = fetched_root / ns / name / version

        if target.exists() and not update:
            actions.append(f"skip @{ns}/{name}:{version} (already synced)")
            continue

        if dry_run:
            verb = "update" if target.exists() else "clone"
            actions.append(f"would {verb} @{ns}/{name}:{version} from {git_url}#{ref}")
            continue

        target.parent.mkdir(parents=True, exist_ok=True)
        if target.exists() and (target / ".git").is_dir():
            subprocess.run(["git", "-C", str(target), "fetch", "--depth", "1", "origin", "--", ref], check=True)
            subprocess.run(["git", "-C", str(target), "checkout", "--force", "FETCH_HEAD"], check=True)
            actions.append(f"updated @{ns}/{name}:{version} -> {ref}")
        else:
            if target.exists():
                safe_remove_entry(target)
            subprocess.run(
                ["git", "clone", "--depth", "1", "--branch", ref, "--", git_url, str(target)],
                check=True,
            )
            actions.append(f"cloned @{ns}/{name}:{version} from {git_url}#{ref}")

    return actions
