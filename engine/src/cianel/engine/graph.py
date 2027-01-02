"""In-memory forward and reverse dependency graph for incremental dev invalidation."""

from __future__ import annotations

from collections import defaultdict
from pathlib import Path


class DependencyGraph:
    """Tracks page -> deps and dep -> pages for fast dirty-set propagation."""

    def __init__(self) -> None:
        self.forward: dict[str, set[Path]] = {}
        self.reverse: dict[Path, set[str]] = defaultdict(set)
        self._resolve_cache: dict[Path, Path] = {}

    def _norm(self, path: Path) -> Path:
        cached = self._resolve_cache.get(path)
        if cached is not None:
            return cached
        resolved = path.resolve()
        self._resolve_cache[path] = resolved
        return resolved

    def update(self, rel_source: str, deps: list[Path]) -> None:
        old = self.forward.pop(rel_source, set())
        for dep in old:
            pages = self.reverse.get(dep)
            if pages:
                pages.discard(rel_source)
                if not pages:
                    del self.reverse[dep]

        new_set = {self._norm(p) for p in deps}
        self.forward[rel_source] = new_set
        for dep in new_set:
            self.reverse[dep].add(rel_source)

    def affected_pages(self, changed_files: list[Path], content_dir: Path) -> set[str]:
        """Return all rel_source pages directly or transitively affected by changed_files."""
        dirty: set[str] = set()
        content_resolved = content_dir.resolve()

        for cur in {p.resolve() for p in changed_files}:
            try:
                rel = cur.relative_to(content_resolved).as_posix()
                if rel in self.forward or cur.suffix == ".typ":
                    dirty.add(rel)
            except ValueError:
                pass

            for page_rel in self.reverse.get(cur, ()):
                dirty.add(page_rel)

        return dirty
