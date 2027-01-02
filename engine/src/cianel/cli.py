"""cianel CLI: build, dev, publish, new, sync-packages, cache, doctor."""

from __future__ import annotations

import argparse
import json
import shutil
import sys
from datetime import date
from pathlib import Path

from cianel import __version__
from cianel.config import load_config
from cianel.engine.builder import BuildContext, SiteBuilder
from cianel.engine.cache import CacheStore
from cianel.engine.compiler import get_typst_version
from cianel.engine.packager import list_staged_packages, stage_packages, sync_local_packages
from cianel.engine.publisher import publish_paths
from cianel.engine.server import run_dev_server
from cianel.plugins.manager import PluginManager

_SCAFFOLDS = {
    "doc": """#import "@cianel/core:0.1.0": doc

#show: doc.with(
  title: "{title}",
  date: "{today}",
  tags: (),
  draft: true,
)

= Heading

Start writing here.
""",
    "slide": """#import "@cianel/core:0.1.0": slide-meta

#slide-meta(
  title: "{title}",
  date: "{today}",
  tags: ("slides",),
  draft: true,
)

#set page(paper: "presentation-16-9", margin: 2cm)

= {title}

Slide content (renders as a pure-web SVG deck by default, or interactive HTML with `touying-html`).
""",
    "page": """#import "@cianel/core:0.1.0": page

#show: page.with(
  title: "{title}",
  date: "{today}",
)

Standalone custom page content.
""",
}


def _cmd_build(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve()
    builder = SiteBuilder(root, is_dev=False)
    stats = builder.build(
        compiler_mode=args.mode,
        jobs=args.jobs,
        no_cache=args.no_cache,
        clean=args.clean,
        with_drafts=True if (args.with_drafts or args.local) else None,
        only_paths=args.only or None,
        changed_only=args.changed,
        since_ref=args.since,
        site_url=args.site_url,
    )
    print(
        f"[cianel] built {stats.total_published} published "
        f"(scanned={stats.total_scanned}, skipped={stats.skipped_unpublished}, "
        f"hits={stats.cache_hits}, compiled={stats.compiled}, hit_rate={stats.hit_rate:.1f}%, "
        f"mode={stats.mode_used}, total={stats.total_ms:.1f}ms)"
    )
    if args.profile:
        for stage, ms in stats.timings_ms.items():
            print(f"  - {stage}: {ms:.1f}ms")
        if stats.bundle_batches:
            print(f"  - bundle_batches={stats.bundle_batches}, fallbacks={stats.bundle_fallbacks}")
        if stats.slide_svg_compiled or stats.cover_compiled or stats.pdf_compiled:
            print(
                f"  - slide_svg_compiled={stats.slide_svg_compiled}, "
                f"cover_compiled={stats.cover_compiled}, pdf_compiled={stats.pdf_compiled}"
            )
    for w in stats.warnings:
        print(f"[warn] {w}")
    for e in stats.errors:
        print(f"[error] {e}", file=sys.stderr)
    return 1 if stats.errors else 0


def _cmd_dev(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve()
    dev_cfg = load_config(root).get("dev", {})
    run_dev_server(
        root=root,
        host=args.host if args.host is not None else str(dev_cfg.get("host", "127.0.0.1")),
        port=args.port if args.port is not None else int(dev_cfg.get("port", 4173)),
        with_search=True if args.with_search else bool(dev_cfg.get("with_search", False)),
        open_browser=True if args.open else bool(dev_cfg.get("open_browser", False)),
    )
    return 0


def _cmd_publish(args: argparse.Namespace) -> int:
    result = publish_paths(
        root=Path(args.root).resolve(),
        raw_paths=args.paths,
        message=args.message,
        mark_published=args.mark_published,
        push=args.push,
        dry_run=args.dry_run,
    )
    if not result.get("ok"):
        for err in result.get("errors", []):
            print(f"[error] {err}", file=sys.stderr)
        return 1
    mode = "dry-run" if result.get("dry_run") else ("committed" if result.get("committed") else "no-changes")
    print(f"[cianel] publish ({mode}): {len(result['files'])} files")
    for f in result["files"]:
        print(f"  + {f}")
    if result.get("marked"):
        print(f"  marked published: {', '.join(result['marked'])}")
    return 0


def _cmd_new(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve()
    config = load_config(root)
    content_dir_rel = str(config["build"]["content_dir"]).replace("\\", "/").strip("/")
    content_dir = root / content_dir_rel
    target = Path(args.path)
    if not target.suffix:
        target = target.with_suffix(".typ")
    if target.is_absolute():
        full = target
    elif content_dir_rel and target.as_posix().startswith(f"{content_dir_rel}/"):
        full = root / target
    else:
        full = content_dir / target
    if full.exists():
        print(f"[error] File already exists: {full}", file=sys.stderr)
        return 1
    full.parent.mkdir(parents=True, exist_ok=True)
    tpl = _SCAFFOLDS[args.type]
    title = args.title or full.stem.replace("-", " ").replace("_", " ").title()
    full.write_text(tpl.format(title=title, today=date.today().isoformat()), encoding="utf-8")
    print(f"[cianel] created {full}")
    return 0


def _cmd_sync_packages(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve()
    config = load_config(root)
    specs = config.get("typst", {}).get("local_packages", [])
    if not specs:
        print("[cianel] no [[typst.local_packages]] declared in site.toml.")
        return 0
    cache_dir = root / config["build"]["cache_dir"]
    actions = sync_local_packages(cache_dir, specs, update=args.update, dry_run=args.dry_run)
    for line in actions:
        print(f"[cianel] {line}")
    return 0


def _cmd_cache(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve()
    config = load_config(root)
    cache_dir = root / config["build"]["cache_dir"]
    store = CacheStore(cache_dir, get_typst_version(config["typst"]["binary"]), __version__)
    if args.action == "stats":
        print(json.dumps(store.stats(), indent=2))
    elif args.action == "clear":
        store.clear()
        print("[cianel] cache cleared.")
    elif args.action == "prune":
        content_dir = root / config["build"]["content_dir"]
        valid = {p.relative_to(content_dir).as_posix() for p in content_dir.rglob("*") if p.is_file()}
        removed = store.prune(valid)
        print(f"[cianel] pruned {removed} stale cache entries.")
    return 0


def _cmd_doctor(args: argparse.Namespace) -> int:
    root = Path(args.root).resolve()
    config = load_config(root)
    cache_dir = root / config["build"]["cache_dir"]
    typst_bin = config["typst"]["binary"]
    try:
        typst_ver = get_typst_version(typst_bin)
    except Exception as exc:
        typst_ver = f"MISSING ({exc})"
    pm = PluginManager(root, config)
    pm.discover_and_setup()
    ctx = BuildContext(
        root=root,
        content_dir=root / config["build"]["content_dir"],
        out_dir=root / config["build"]["out_dir"],
        cache_dir=cache_dir,
        config=config,
        is_dev=False,
        content_types={},
    )
    stage_dir = stage_packages(root, cache_dir, pm.collect_typst_packages(ctx))
    staged = list_staged_packages(stage_dir)
    feeds_cfg = config.get("feeds", {})
    enabled_feeds = [
        k for k in ("rss", "atom", "sitemap", "robots")
        if feeds_cfg.get("enabled", True) and feeds_cfg.get(k, True)
    ]
    info = {
        "cianel_version": __version__,
        "python": sys.version.split()[0],
        "typst": typst_ver,
        "uv": shutil.which("uv") or "not found",
        "pagefind": shutil.which("pagefind") or "not found (using builtin JSON search fallback)",
        "site_url": config["site"]["url"],
        "publish_mode": "blacklist" if config["publish"].get("default_publish", True) else "whitelist",
        "pdf_default": bool(config["build"].get("pdf", False)),
        "feeds": enabled_feeds,
        "plugins": [p.name for p in pm.plugins],
        "staged_packages": staged,
        "touying_html_ready": (
            any("touying-html" in pkg for pkg in staged)
            and any("zoetrope" in pkg for pkg in staged)
        ),
        "root": str(root),
    }
    if args.json:
        print(json.dumps(info, ensure_ascii=False, indent=2))
    else:
        for k, v in info.items():
            print(f"{k}: {v}")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="cianel", description="Fast Typst 0.15 static site engine")
    parser.add_argument("--root", default=".", help="Project root directory (default: .)")
    sub = parser.add_subparsers(dest="command", required=True)

    p_build = sub.add_parser("build", help="Build the static site")
    p_build.add_argument("--mode", choices=["auto", "parallel", "bundle"], default=None)
    p_build.add_argument("--jobs", "-j", type=int, default=None)
    p_build.add_argument("--no-cache", action="store_true")
    p_build.add_argument("--clean", action="store_true")
    p_build.add_argument("--with-drafts", action="store_true")
    p_build.add_argument("--local", action="store_true", help="Include local-only folders and drafts for local preview")
    p_build.add_argument("--only", nargs="+", default=None, help="Compile only selected paths/dirs")
    p_build.add_argument("--changed", action="store_true", help="Compile only git-changed content")
    p_build.add_argument("--since", default=None, help="Compile content changed since git ref")
    p_build.add_argument("--site-url", default=None, help="Override canonical site.url for feeds/sitemap/permalinks")
    p_build.add_argument("--profile", action="store_true", help="Print per-stage timings")
    p_build.set_defaults(func=_cmd_build)

    p_dev = sub.add_parser("dev", help="Start live-reload preview server")
    p_dev.add_argument("--host", default=None)
    p_dev.add_argument("--port", type=int, default=None)
    p_dev.add_argument("--with-search", action="store_true")
    p_dev.add_argument("--open", action="store_true")
    p_dev.set_defaults(func=_cmd_dev)

    p_pub = sub.add_parser("publish", help="Validate, gather --deps, and selectively git commit paths")
    p_pub.add_argument("paths", nargs="+")
    p_pub.add_argument("-m", "--message", default=None)
    p_pub.add_argument("--mark-published", action="store_true")
    p_pub.add_argument("--push", action="store_true")
    p_pub.add_argument("--dry-run", action="store_true")
    p_pub.set_defaults(func=_cmd_publish)

    p_new = sub.add_parser("new", help="Create a new Typst document from template")
    p_new.add_argument("type", choices=["doc", "slide", "page"])
    p_new.add_argument("path")
    p_new.add_argument("--title", default=None)
    p_new.set_defaults(func=_cmd_new)

    p_sync = sub.add_parser("sync-packages", help="Sync [[typst.local_packages]] from git")
    p_sync.add_argument("--update", action="store_true")
    p_sync.add_argument("--dry-run", action="store_true")
    p_sync.set_defaults(func=_cmd_sync_packages)

    p_cache = sub.add_parser("cache", help="Inspect or manage .cianel-cache")
    p_cache.add_argument("action", choices=["stats", "clear", "prune"])
    p_cache.set_defaults(func=_cmd_cache)

    p_doc = sub.add_parser("doctor", help="Check environment, Typst packages, plugins, and Pagefind")
    p_doc.add_argument("--json", action="store_true")
    p_doc.set_defaults(func=_cmd_doctor)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return int(args.func(args))


if __name__ == "__main__":
    raise SystemExit(main())
