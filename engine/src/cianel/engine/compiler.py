"""Typst 0.15 CLI wrapper for single-pass HTML compilation, SVG slides, covers, and opt-in PDF downloads."""

from __future__ import annotations

import json
import re
import subprocess
import tempfile
from pathlib import Path
from typing import Any

from cianel.engine.cache import normalize_dep_path, retry_on_lock
from cianel.engine.html_post import (  # noqa: F401 - re-exported for compatibility
    _normalize_meta,
    build_toc_tree,
    compute_text_metrics,
    parse_typst_html,
)
from cianel.text import slugify_heading  # noqa: F401 - re-exported for compatibility


def get_typst_version(binary: str = "typst") -> str:
    """Return the Typst CLI version string."""
    proc = subprocess.run([binary, "--version"], capture_output=True, text=True, encoding="utf-8")
    if proc.returncode != 0:
        raise RuntimeError(f"Failed to execute '{binary} --version': {proc.stderr.strip()}")
    return proc.stdout.strip()


def _build_common_cli_args(args: dict[str, Any], fmt: str, features: list[str]) -> list[str]:
    cmd = [args["binary"], "compile"]
    if features:
        cmd.extend(["--features", ",".join(features)])
    cmd.extend(["--format", fmt])
    cmd.extend(["--root", args["root"]])
    if args.get("package_path"):
        cmd.extend(["--package-path", args["package_path"]])
    if not args.get("use_system_fonts", False):
        cmd.append("--ignore-system-fonts")
    for fp in args.get("font_paths", []):
        cmd.extend(["--font-path", fp])
    for k, v in (args.get("inputs") or {}).items():
        cmd.extend(["--input", f"{k}={v}"])
    cmd.extend(["-j", "1"])
    return cmd


def _read_deps_json(deps_file: Path, root: Path) -> list[str]:
    if not deps_file.is_file():
        return []
    try:
        data = json.loads(deps_file.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return []
    out: list[str] = []
    for raw in data.get("inputs", []):
        norm = normalize_dep_path(raw, root)
        if norm is not None:
            out.append(str(norm))
    return out


def compile_html_single(args: dict[str, Any]) -> dict[str, Any]:
    """Worker-safe single-file HTML compilation with --deps json extraction."""
    source = Path(args["source"])
    root = Path(args["root"])
    rel_source = args["rel_source"]
    features = list(args.get("features") or ["html"])
    if "html" not in features:
        features.append("html")

    with tempfile.TemporaryDirectory(prefix="cianel_c_") as tmp_dir:
        tmp = Path(tmp_dir)
        out_html = tmp / "out.html"
        deps_file = tmp / "deps.json"
        cmd = _build_common_cli_args(args, "html", features)
        cmd.extend(["--deps", str(deps_file), "--deps-format", "json", str(source), str(out_html)])
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if proc.returncode != 0:
            return {
                "ok": False,
                "rel_source": rel_source,
                "source": str(source),
                "error": (proc.stderr or proc.stdout).strip(),
            }
        raw_html = out_html.read_text(encoding="utf-8")
        deps = _read_deps_json(deps_file, root)

    meta, body_html, toc, extra_styles = parse_typst_html(raw_html)
    return {
        "ok": True,
        "rel_source": rel_source,
        "source": str(source),
        "meta": meta,
        "body_html": body_html,
        "toc": toc,
        "extra_styles": extra_styles,
        "raw_html": raw_html if args.get("keep_raw", False) else "",
        "deps": deps,
        "warnings": proc.stderr.strip() if proc.stderr else "",
    }


def _run_paged_compile(
    args: dict[str, Any],
    fmt: str,
    output: Path,
    extra_args: tuple[str, ...] = (),
    use_system_fonts_default: bool = True,
) -> dict[str, Any]:
    """Run a paged Typst compilation (pdf/svg/png) with --deps json extraction."""
    source = Path(args["source"])
    root = Path(args["root"])
    paged_args = {**args, "use_system_fonts": bool(args.get("use_system_fonts", use_system_fonts_default))}
    with tempfile.TemporaryDirectory(prefix=f"cianel_{fmt}_") as tmp_dir:
        deps_file = Path(tmp_dir) / "deps.json"
        cmd = _build_common_cli_args(paged_args, fmt, [])
        cmd.extend(extra_args)
        cmd.extend(["--deps", str(deps_file), "--deps-format", "json", str(source), str(output)])
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if proc.returncode != 0:
            return {
                "ok": False,
                "rel_source": args["rel_source"],
                "error": (proc.stderr or proc.stdout).strip(),
            }
        deps = _read_deps_json(deps_file, root)
    return {
        "ok": True,
        "rel_source": args["rel_source"],
        "deps": deps,
    }


def compile_pdf_single(args: dict[str, Any]) -> dict[str, Any]:
    """Worker-safe single-file PDF compilation for opt-in web PDF downloads."""
    out_pdf = Path(args["output"])
    out_pdf.parent.mkdir(parents=True, exist_ok=True)
    # System fonts are enabled by default for PDF export so CJK glyphs render cleanly.
    res = _run_paged_compile(args, "pdf", out_pdf, use_system_fonts_default=True)
    if res.get("ok"):
        res["output"] = str(out_pdf)
    return res


def _slide_page_sort_key(path: Path) -> tuple[int, str]:
    m = re.search(r"-(\d+)\.svg$", path.name)
    return (int(m.group(1)) if m else 0, path.name)


def compile_slide_svgs(args: dict[str, Any]) -> dict[str, Any]:
    """Compile a paged presentation `.typ` into numerically ordered `slide-{p}.svg` pages."""
    out_dir = Path(args["output_dir"])
    if out_dir.is_dir():
        for old in out_dir.glob("slide-*.svg"):
            retry_on_lock(lambda p=old: p.unlink(missing_ok=True))
    out_dir.mkdir(parents=True, exist_ok=True)
    # System fonts are enabled by default for SVG slides so CJK text renders crisply.
    svg_args = {**args, "use_system_fonts": bool(args.get("slide_use_system_fonts", True))}
    res = _run_paged_compile(svg_args, "svg", out_dir / "slide-{p}.svg", use_system_fonts_default=True)
    if not res.get("ok"):
        return res
    svg_files = sorted(out_dir.glob("slide-*.svg"), key=_slide_page_sort_key)
    res["output_dir"] = str(out_dir)
    res["files"] = [p.name for p in svg_files]
    return res


def compile_cover_png(args: dict[str, Any]) -> dict[str, Any]:
    """Worker-safe first-page PNG cover export for slides."""
    out_png = Path(args["output"])
    ppi = str(args.get("ppi", 144))
    out_png.parent.mkdir(parents=True, exist_ok=True)
    res = _run_paged_compile(
        args,
        "png",
        out_png,
        extra_args=("--pages", "1", "--ppi", ppi),
        use_system_fonts_default=True,
    )
    if res.get("ok"):
        res["output"] = str(out_png)
    return res


def query_paged_meta(args: dict[str, Any]) -> dict[str, Any]:
    """Extract <cianel-meta> from a paged Typst document."""
    source = Path(args["source"])
    cmd = [args["binary"], "query", "--root", args["root"]]
    if args.get("package_path"):
        cmd.extend(["--package-path", args["package_path"]])
    if not args.get("use_system_fonts", True):
        cmd.append("--ignore-system-fonts")
    for fp in args.get("font_paths", []):
        cmd.extend(["--font-path", fp])
    for k, v in (args.get("inputs") or {}).items():
        cmd.extend(["--input", f"{k}={v}"])
    cmd.extend(["--field", "value", "--one", str(source), "<cianel-meta>"])
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if proc.returncode != 0:
        return {"_query_error": (proc.stderr or proc.stdout).strip() or "query failed"}
    try:
        val = json.loads(proc.stdout)
        return _normalize_meta(val) if isinstance(val, dict) else {}
    except json.JSONDecodeError:
        return {"_query_error": (proc.stderr or proc.stdout).strip() or "query failed"}
