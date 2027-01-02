"""Pure text, slug, and URL helpers shared across engine, plugins, and themes."""

from __future__ import annotations

import re
from urllib.parse import quote, urlsplit

_HEADING_SLUG_RE = re.compile(r"[^\w\u4e00-\u9fff-]+", re.UNICODE)
_TAG_SLUG_RE = re.compile(r"[^\w\u4e00-\u9fff/-]+", re.UNICODE)


def slugify_heading(text: str, seen: dict[str, int]) -> str:
    """Return a deterministic unique slug for a document heading."""
    clean = _HEADING_SLUG_RE.sub("-", text.strip().lower()).strip("-") or "section"
    count = seen.get(clean, 0)
    seen[clean] = count + 1
    return clean if count == 0 else f"{clean}-{count}"


def tag_to_slug(tag: str) -> str:
    """Convert a hierarchical tag (e.g. 'Sys/OS') into a URL-safe slug ('sys/os')."""
    parts = [p.strip().lower() for p in tag.split("/") if p.strip()]
    clean = [_TAG_SLUG_RE.sub("-", p).strip("-") or "tag" for p in parts]
    return "/".join(clean)


def encode_url_path(path: str) -> str:
    """Percent-encode a URL path while preserving '%' so already-encoded paths are never double-encoded."""
    return quote(path, safe="/:@!$&'()*+,;=-._~%")


def build_absolute_url(site_url: str, route: str, base_path: str = "") -> str:
    """Join site_url, optional base_path (avoiding double-prefixing), and encoded route."""
    base_url = (site_url or "").rstrip("/")
    norm_base = "/" + base_path.strip("/") if base_path and base_path.strip("/") else ""
    if norm_base == "/":
        norm_base = ""
    encoded_route = encode_url_path(route)
    if not encoded_route.startswith("/"):
        encoded_route = "/" + encoded_route if encoded_route else "/"

    if not base_url:
        return f"{encode_url_path(norm_base)}{encoded_route}"

    site_path = urlsplit(base_url).path.rstrip("/")
    needs_base = bool(norm_base) and site_path != norm_base and not site_path.endswith(norm_base)
    prefix = f"{base_url}{encode_url_path(norm_base)}" if needs_base else base_url
    return f"{prefix}{encoded_route}"
