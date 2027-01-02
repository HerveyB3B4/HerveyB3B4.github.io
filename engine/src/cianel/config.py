"""Configuration loading, automatic site URL resolution, and deep defaults for site.toml."""

from __future__ import annotations

import copy
import os
import tomllib
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

_PLACEHOLDER_URLS = frozenset({
    "",
    "auto",
    "https://example.com",
    "http://example.com",
    "https://example.github.io",
    "http://example.github.io",
})

DEFAULT_CONFIG: dict[str, Any] = {
    "site": {
        "title": "Cianel",
        "author": "Author",
        "description": "Personal homepage, technical notes, and essays built with Typst.",
        "url": "auto",
        "base_path": "",
        "lang": "en",
        "favicon": "",
        "logo": "",
        "handle": "",
    },
    "license": {
        "enabled": True,
        "name": "CC BY-NC-SA 4.0",
        "url": "https://creativecommons.org/licenses/by-nc-sa/4.0/",
        "author": "",
        "notice": "Unless otherwise noted, this work is licensed under {license}. Attribution required.",
        "show_permalink": True,
    },
    "profile": {
        "headline": "Hello, welcome to my site",
        "bio": "Technical essays, tutorials, and research notes built with Typst 0.15 and Cianel.",
        "links": [],
        "projects": [],
    },
    "home": {
        "recent_limit": 8,
        "top_tags_limit": 10,
        "recent_heading": "Recent writing",
        "projects_heading": "Projects",
    },
    "footer": {
        "show_nav": True,
        "show_rss": True,
        "show_powered_by": True,
        "extra_text": "",
    },
    "feeds": {
        "enabled": True,
        "rss": True,
        "rss_path": "rss.xml",
        "atom": True,
        "atom_path": "atom.xml",
        "sitemap": True,
        "robots": True,
        "limit": 30,
        "full_content": False,
        "include_types": [],
        "exclude_tags": [],
        "exclude_paths": [],
    },
    "build": {
        "content_dir": "content",
        "out_dir": "_site",
        "cache_dir": ".cianel-cache",
        "compiler_mode": "parallel",  # "parallel" | "auto" | "bundle"
        "bundle_threshold": 32,
        "bundle_batch_size": 24,
        "jobs": 0,
        "clean": False,
        "with_drafts": False,
        "pdf": False,  # Global opt-in default for web ↓ PDF download button
    },
    "dev": {
        "host": "127.0.0.1",
        "port": 4173,
        "open_browser": False,
        "with_search": False,
    },
    "publish": {
        "default_publish": True,  # True=blacklist, False=whitelist
        # Previewable in `cianel dev` / `build --local` with [LOCAL], omitted from production _site/.
        "local_only": ["_wip/**", "**/local/**", "**/private/**"],
        "include": [],
        "exclude": [],  # Hard scan-ignore merged with .cianelignore (e.g. "**/assets/**")
        "ignore_file": ".cianelignore",
    },
    "typst": {
        "binary": "typst",
        "use_system_fonts": False,
        "font_paths": [],
        "features": ["html"],
        "extra_inputs": {},
        "local_packages": [],
    },
    "theme": {
        "name": "qianmo",
        "color_mode": "auto",
        "prose_font": "sans",  # "sans" | "serif" | "mono"
        "margin_notes": True,
        "override_css": "themes/override/override.css",
        "override_templates": "themes/override/templates",
        "layout": {},
        "colors": {
            "light": {},
            "dark": {},
        },
        "fonts": {
            "webfont_css": [
                "https://cdn.jsdelivr.net/npm/lxgw-wenkai-screen-webfont@1.7.0/lxgwwenkaiscreen.css",
                "https://fontsapi.zeoseven.com/442/main/result.css",
            ],
        },
    },
    "nav": [
        {"label": "Home", "href": "/"},
        {"label": "Archive", "href": "/archive/"},
        {"label": "Tags", "href": "/tags/"},
        {"label": "About", "href": "/about/"},
    ],
    "types": {},
    "plugins": {
        "docs": {
            "enabled": True,
            "auto_tree": True,
        },
        "slides": {
            "enabled": True,
            "mode": "touying_html",
            "emit_cover": False,
            "cover_ppi": 144,
        },
        "archive": {
            "enabled": True,
        },
        "tags": {
            "enabled": True,
            "separator": "/",
            "min_count": 1,
            "related_count": 5,
        },
        "search": {
            "enabled": True,
            "engine": "auto",  # "auto" | "pagefind" | "builtin"
        },
        "backlinks": {
            "enabled": True,
        },
        "comments": {
            "enabled": False,
            "repo": "",
            "repo_id": "",
            "category": "",
            "category_id": "",
            "mapping": "pathname",
            "theme": "preferred_color_scheme",
        },
    },
}


def _deep_merge(base: dict[str, Any], override: dict[str, Any]) -> dict[str, Any]:
    out = copy.deepcopy(base)
    for key, value in override.items():
        if key in out and isinstance(out[key], dict) and isinstance(value, dict):
            out[key] = _deep_merge(out[key], value)
        else:
            out[key] = copy.deepcopy(value)
    return out


def resolve_site_url(root: Path, config: dict[str, Any], cli_url: str | None = None) -> str:
    """Resolve canonical site URL: CLI/env -> explicit site.url -> CNAME -> GITHUB_REPOSITORY -> fallback."""
    explicit_override = (cli_url or os.environ.get("CIANEL_SITE_URL") or "").strip().rstrip("/")
    if explicit_override:
        return explicit_override

    raw_url = str(config.get("site", {}).get("url") or "").strip().rstrip("/")
    if raw_url.lower() not in _PLACEHOLDER_URLS:
        return raw_url

    content_dir = root / str(config.get("build", {}).get("content_dir", "content"))
    for cname_path in (root / "CNAME", content_dir / "CNAME"):
        if cname_path.is_file():
            domain = cname_path.read_text(encoding="utf-8").strip().splitlines()[0].strip() if cname_path.stat().st_size else ""
            if domain:
                domain = domain.removeprefix("https://").removeprefix("http://").strip("/")
                if domain:
                    return f"https://{domain}"

    gh_repo = os.environ.get("GITHUB_REPOSITORY", "").strip()
    if "/" in gh_repo:
        owner, repo = gh_repo.split("/", 1)
        owner_l = owner.lower()
        if repo.lower() == f"{owner_l}.github.io":
            return f"https://{owner_l}.github.io"
        return f"https://{owner_l}.github.io/{repo}"

    if raw_url and raw_url.lower() != "auto":
        return raw_url
    return "https://example.com"


def resolve_base_path(config: dict[str, Any], is_dev: bool = False) -> str:
    """Resolve URL base path for subpath hosting (e.g. '/notes'), or '' on root/dev."""
    if is_dev:
        return ""
    explicit = str(config.get("site", {}).get("base_path") or "").strip()
    if explicit:
        cleaned = "/" + explicit.strip("/")
        return "" if cleaned == "/" else cleaned
    parsed = urlparse(str(config.get("site", {}).get("url") or ""))
    path = parsed.path.rstrip("/")
    return "" if path in ("", "/") else path


def load_config(
    root: Path,
    config_path: Path | None = None,
    site_url_override: str | None = None,
) -> dict[str, Any]:
    """Load, deep-merge site.toml relative to root, and resolve canonical site.url."""
    path = config_path or (root / "site.toml")
    if path.is_file():
        with path.open("rb") as fh:
            raw = tomllib.load(fh)
        merged = _deep_merge(DEFAULT_CONFIG, raw)
        # Backwards compatibility: honor legacy [plugins.archive].feed_limit if [feeds].limit is unset.
        legacy_limit = raw.get("plugins", {}).get("archive", {}).get("feed_limit")
        if legacy_limit is not None and "limit" not in raw.get("feeds", {}):
            merged["feeds"]["limit"] = int(legacy_limit)
    else:
        merged = copy.deepcopy(DEFAULT_CONFIG)

    merged["site"]["url"] = resolve_site_url(root, merged, cli_url=site_url_override)
    return merged


def is_plugin_enabled(config: dict[str, Any], name: str, default: bool = True) -> bool:
    """Return whether a named plugin is enabled in config."""
    plugin_cfg = config.get("plugins", {}).get(name)
    if isinstance(plugin_cfg, dict):
        return bool(plugin_cfg.get("enabled", default))
    return default
