"""Persistent incremental build cache keyed by source + Typst --deps + env hashes."""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import stat
import time
import uuid
from collections.abc import Callable
from pathlib import Path
from typing import Any, TypeVar

SCHEMA_VERSION = 1
_RACY_MTIME_WINDOW_NS = 1_000_000_000  # 1s safety guard against coarse FS timestamps
_WIN_LOCK_ERRORS = (5, 32)  # ERROR_ACCESS_DENIED, ERROR_SHARING_VIOLATION
_T = TypeVar("_T")


def retry_on_lock(fn: Callable[[], _T], max_retries: int = 6) -> _T:
    """Retry a filesystem operation on transient PermissionError or Windows lock errors."""
    attempt = 0
    while True:
        try:
            return fn()
        except OSError as exc:
            is_lock = isinstance(exc, PermissionError) or getattr(exc, "winerror", None) in _WIN_LOCK_ERRORS
            if not is_lock or attempt >= max_retries - 1:
                raise
            time.sleep(0.02 * (2 ** attempt))
            attempt += 1


def _atomic_replace_text(target: Path, text: str, max_retries: int = 6) -> None:
    """Atomically write text via unique temp file and retry os.replace on transient Windows locks."""
    target.parent.mkdir(parents=True, exist_ok=True)
    tmp = target.with_name(f"{target.name}.{os.getpid()}.{uuid.uuid4().hex[:8]}.tmp")
    tmp.write_text(text, encoding="utf-8")
    try:
        retry_on_lock(lambda: os.replace(tmp, target), max_retries=max_retries)
    except Exception:
        tmp.unlink(missing_ok=True)
        raise


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_text(text: str) -> str:
    return sha256_bytes(text.encode("utf-8"))


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def normalize_dep_path(raw: str, root: Path | None = None) -> Path | None:
    """Normalize a dependency path emitted by `typst --deps-format json`."""
    if not raw or "<stdin>" in raw:
        return None
    cleaned = raw[4:] if raw.startswith("\\\\?\\") else raw
    p = Path(cleaned)
    if not p.is_absolute() and root is not None:
        p = root / p
    try:
        resolved = p.resolve()
    except OSError:
        return None
    return resolved if resolved.is_file() else None


class CacheStore:
    """Manages .cianel-cache/manifest.json, HTML fragments, and auxiliary artifacts."""

    def __init__(self, cache_dir: Path, typst_version: str, engine_version: str) -> None:
        self.cache_dir = cache_dir
        self.manifest_path = cache_dir / "manifest.json"
        self.fragments_dir = cache_dir / "fragments"
        self.styles_dir = cache_dir / "styles"
        self.artifacts_dir = cache_dir / "artifacts"
        self.typst_version = typst_version
        self.engine_version = engine_version
        self.entries: dict[str, dict[str, Any]] = {}
        self._file_stats: dict[str, tuple[int, int, str]] = {}  # key -> (mtime_ns, size, sha256)
        self._saved_ns: int = 0
        self._file_hash_memo: dict[Path, str] = {}
        self._load()

    def _load(self) -> None:
        if not self.manifest_path.is_file():
            return
        try:
            data = json.loads(self.manifest_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return
        if (
            data.get("schema_version") == SCHEMA_VERSION
            and data.get("typst_version") == self.typst_version
            and data.get("engine_version") == self.engine_version
            and isinstance(data.get("entries"), dict)
        ):
            self.entries = data["entries"]
            self._saved_ns = int(data.get("saved_ns", 0) or 0)
            raw_stats = data.get("file_stats", {})
            if isinstance(raw_stats, dict):
                for k, v in raw_stats.items():
                    if isinstance(v, list) and len(v) == 3:
                        self._file_stats[str(k)] = (int(v[0]), int(v[1]), str(v[2]))

    def begin_build(self) -> None:
        """Clear per-build file hash memo so edits between rebuilds are always detected."""
        self._file_hash_memo.clear()

    def hash_file_cached(self, path: Path) -> str | None:
        """3-tier file hash lookup: RAM memo -> 1s racy-mtime stat shortcut -> SHA-256."""
        if path in self._file_hash_memo:
            return self._file_hash_memo[path]
        key = str(path)
        try:
            st = path.stat()
        except OSError:
            return None
        if not stat.S_ISREG(st.st_mode):
            return None
        prev = self._file_stats.get(key)
        # Skip hashing only when mtime+size match AND the file is older than the 1s racy-mtime window.
        if (
            prev is not None
            and prev[0] == st.st_mtime_ns
            and prev[1] == st.st_size
            and self._saved_ns > 0
            and st.st_mtime_ns < self._saved_ns - _RACY_MTIME_WINDOW_NS
        ):
            digest = prev[2]
            self._file_hash_memo[path] = digest
            return digest
        try:
            digest = sha256_file(path)
        except OSError:
            return None
        self._file_stats[key] = (st.st_mtime_ns, st.st_size, digest)
        self._file_hash_memo[path] = digest
        return digest

    def _deps_fresh(self, deps: dict[str, str]) -> bool:
        for dep_path_str, expected_hash in deps.items():
            actual = self.hash_file_cached(Path(dep_path_str))
            if actual is None or actual != expected_hash:
                return False
        return True

    def _hash_deps(self, dep_paths: list[Path]) -> dict[str, str]:
        deps_map: dict[str, str] = {}
        for dp in sorted(set(dep_paths), key=str):
            h = self.hash_file_cached(dp)
            if h is not None:
                deps_map[str(dp)] = h
        return deps_map

    def _check_fresh_meta(self, meta_dict: dict[str, Any], source_path: Path, env_hash: str) -> bool:
        if meta_dict.get("env_hash") != env_hash:
            return False
        src_hash = self.hash_file_cached(source_path)
        if src_hash is None or src_hash != meta_dict.get("source_hash"):
            return False
        return self._deps_fresh(meta_dict.get("deps", {}))

    def _build_artifact_record(
        self,
        source_path: Path,
        env_hash: str,
        dir_or_file: Path,
        dep_paths: list[Path],
        files: list[str] | None = None,
    ) -> dict[str, Any]:
        record: dict[str, Any] = {
            "env_hash": env_hash,
            "source_hash": self.hash_file_cached(source_path) or "",
            "deps": self._hash_deps(dep_paths),
            "path": dir_or_file.relative_to(self.cache_dir).as_posix(),
        }
        if files is not None:
            record["files"] = list(files)
        return record

    def is_html_fresh(self, rel_source: str, source_path: Path, env_hash: str) -> dict[str, Any] | None:
        """Return cached entry iff env_hash, fragment file, source SHA-256, and all --deps match."""
        entry = self.entries.get(rel_source)
        if not entry:
            return None
        body_rel = entry.get("body_file")
        if not body_rel or not (self.cache_dir / body_rel).is_file():
            return None
        if not self._check_fresh_meta(entry, source_path, env_hash):
            return None
        return entry

    def is_artifact_fresh(self, rel_source: str, kind: str, source_path: Path, env_hash: str) -> Path | None:
        entry = self.entries.get(rel_source)
        art = entry.get("artifacts", {}).get(kind) if entry else None
        if not isinstance(art, dict):
            return None
        art_path = self.cache_dir / art.get("path", "")
        if not art_path.is_file():
            return None
        if not self._check_fresh_meta(art, source_path, env_hash):
            return None
        return art_path

    def is_artifact_dir_fresh(
        self,
        rel_source: str,
        kind: str,
        source_path: Path,
        env_hash: str,
    ) -> tuple[Path, list[str]] | None:
        """Return (dir, files) iff env_hash, every cached file, source hash, and all --deps match."""
        entry = self.entries.get(rel_source)
        art = entry.get("artifacts", {}).get(kind) if entry else None
        if not isinstance(art, dict):
            return None
        art_dir = self.cache_dir / art.get("path", "")
        files = list(art.get("files") or [])
        if not art_dir.is_dir() or not files or any(not (art_dir / name).is_file() for name in files):
            return None
        if not self._check_fresh_meta(art, source_path, env_hash):
            return None
        return art_dir, files

    def store_artifact_dir(
        self,
        rel_source: str,
        kind: str,
        source_path: Path,
        env_hash: str,
        dir_path: Path,
        files: list[str],
        dep_paths: list[Path],
    ) -> None:
        entry = self.entries.setdefault(rel_source, {"artifacts": {}})
        entry.setdefault("artifacts", {})[kind] = self._build_artifact_record(
            source_path, env_hash, dir_path, dep_paths, files=files
        )

    def store_html(
        self,
        rel_source: str,
        source_path: Path,
        env_hash: str,
        body_html: str,
        meta: dict[str, Any],
        toc: list[dict[str, Any]],
        extra_styles: list[str],
        dep_paths: list[Path],
        reading_minutes: int = 1,
        plain_excerpt: str = "",
    ) -> dict[str, Any]:
        self.fragments_dir.mkdir(parents=True, exist_ok=True)
        self.styles_dir.mkdir(parents=True, exist_ok=True)

        key_id = sha256_text(rel_source)[:16]
        body_rel = f"fragments/{key_id}.html"
        (self.cache_dir / body_rel).write_text(body_html, encoding="utf-8")

        styles_rel: str | None = None
        if extra_styles:
            styles_rel = f"styles/{key_id}.json"
            (self.cache_dir / styles_rel).write_text(
                json.dumps(extra_styles, ensure_ascii=False),
                encoding="utf-8",
            )

        existing_arts = self.entries.get(rel_source, {}).get("artifacts", {})
        entry: dict[str, Any] = {
            "source_hash": self.hash_file_cached(source_path) or "",
            "env_hash": env_hash,
            "deps": self._hash_deps(dep_paths),
            "body_file": body_rel,
            "styles_file": styles_rel,
            "meta": meta,
            "toc": toc,
            "reading_minutes": reading_minutes,
            "plain_excerpt": plain_excerpt,
            "artifacts": existing_arts,
        }
        self.entries[rel_source] = entry
        return entry

    def store_artifact(
        self,
        rel_source: str,
        kind: str,
        source_path: Path,
        env_hash: str,
        artifact_path: Path,
        dep_paths: list[Path],
    ) -> None:
        entry = self.entries.setdefault(rel_source, {"artifacts": {}})
        entry.setdefault("artifacts", {})[kind] = self._build_artifact_record(
            source_path, env_hash, artifact_path, dep_paths
        )

    def read_fragment(self, entry: dict[str, Any]) -> tuple[str, list[str]]:
        body_html = (self.cache_dir / entry["body_file"]).read_text(encoding="utf-8")
        styles: list[str] = []
        styles_rel = entry.get("styles_file")
        if styles_rel and (self.cache_dir / styles_rel).is_file():
            try:
                styles = json.loads((self.cache_dir / styles_rel).read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                styles = []
        return body_html, styles

    def save(self) -> None:
        """Atomically persist compact manifest.json (temp write + os.replace avoids partial files)."""
        self.cache_dir.mkdir(parents=True, exist_ok=True)
        now_ns = time.time_ns()
        self._saved_ns = now_ns
        payload = {
            "schema_version": SCHEMA_VERSION,
            "typst_version": self.typst_version,
            "engine_version": self.engine_version,
            "saved_ns": now_ns,
            "file_stats": {k: [v[0], v[1], v[2]] for k, v in self._file_stats.items()},
            "entries": self.entries,
        }
        _atomic_replace_text(
            self.manifest_path,
            json.dumps(payload, ensure_ascii=False, separators=(",", ":")),
        )

    def prune(self, valid_rel_sources: set[str]) -> int:
        removed = 0
        for key in list(self.entries.keys()):
            if key not in valid_rel_sources:
                entry = self.entries.pop(key)
                for field_name in ("body_file", "styles_file"):
                    rel = entry.get(field_name)
                    if rel:
                        (self.cache_dir / rel).unlink(missing_ok=True)
                for art in entry.get("artifacts", {}).values():
                    if isinstance(art, dict) and art.get("path"):
                        target = self.cache_dir / art["path"]
                        if target.is_dir():
                            shutil.rmtree(target, ignore_errors=True)
                        else:
                            target.unlink(missing_ok=True)
                removed += 1
        if removed:
            self.save()
        return removed

    def clear(self) -> None:
        for sub in (self.fragments_dir, self.styles_dir, self.artifacts_dir, self.cache_dir / "bundles"):
            if sub.is_dir():
                shutil.rmtree(sub, ignore_errors=True)
        self.manifest_path.unlink(missing_ok=True)
        self.entries.clear()
        self._file_stats.clear()
        self._saved_ns = 0

    def stats(self) -> dict[str, Any]:
        total_bytes = 0
        file_count = 0
        if self.cache_dir.is_dir():
            for p in self.cache_dir.rglob("*"):
                if p.is_file() and "packages" not in p.parts:
                    total_bytes += p.stat().st_size
                    file_count += 1
        return {
            "entries": len(self.entries),
            "files": file_count,
            "size_bytes": total_bytes,
            "size_mb": round(total_bytes / (1024 * 1024), 2),
        }
