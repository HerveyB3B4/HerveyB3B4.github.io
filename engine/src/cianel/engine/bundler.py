"""Typst 0.15 experimental bundle-export batch compiler with per-file fallback."""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path
from typing import Any

from cianel.engine.compiler import _build_common_cli_args, _read_deps_json, parse_typst_html


def _escape_typst_str(val: str) -> str:
    return val.replace("\\", "\\\\").replace('"', '\\"')


def compile_html_bundle_batch(batch_args: dict[str, Any]) -> dict[str, Any]:
    """Compile a batch of standard HTML Typst documents in one Typst 0.15 bundle invocation.

    If the batch fails (e.g., a syntax error in one page), returns fallback_needed=True
    so the builder retries the batch individually to isolate the offending file.
    """
    items: list[dict[str, Any]] = batch_args["items"]
    root = Path(batch_args["root"])
    features = list(batch_args.get("features") or ["html"])
    for f in ("html", "bundle"):
        if f not in features:
            features.append(f)

    # IMPORTANT: Place the generated entry inside root (under .cianel-cache/bundles)
    # so Typst can resolve `#include "/<rel>"` cleanly against --root.
    bundles_dir = Path(batch_args["bundles_dir"])
    bundles_dir.mkdir(parents=True, exist_ok=True)
    entry_file = bundles_dir / f"batch_{batch_args['batch_id']}.typ"

    lines: list[str] = []
    for idx, item in enumerate(items):
        src = Path(item["source"]).resolve()
        rel_from_root = "/" + src.relative_to(root.resolve()).as_posix()
        lines.append(f'#document("{idx}.html")[#include "{_escape_typst_str(rel_from_root)}"]')
    entry_file.write_text("\n".join(lines) + "\n", encoding="utf-8")

    try:
        with tempfile.TemporaryDirectory(prefix="cianel_b_") as tmp_dir:
            tmp = Path(tmp_dir)
            out_dir = tmp / "out"
            deps_file = tmp / "deps.json"
            out_dir.mkdir(parents=True, exist_ok=True)
            cmd = _build_common_cli_args(batch_args, "bundle", features)
            cmd.extend(["--deps", str(deps_file), "--deps-format", "json", str(entry_file), str(out_dir)])
            proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
            if proc.returncode != 0:
                return {
                    "ok": False,
                    "fallback_needed": True,
                    "items": items,
                    "error": (proc.stderr or proc.stdout).strip(),
                }

            batch_deps = _read_deps_json(deps_file, root)
            entry_str = str(entry_file.resolve())
            shared_deps = [d for d in batch_deps if d != entry_str]

            results: list[dict[str, Any]] = []
            for idx, item in enumerate(items):
                html_file = out_dir / f"{idx}.html"
                if not html_file.is_file():
                    return {
                        "ok": False,
                        "fallback_needed": True,
                        "items": items,
                        "error": f"Missing bundle output {idx}.html for {item['rel_source']}",
                    }
                raw_html = html_file.read_text(encoding="utf-8")
                meta, body_html, toc, extra_styles = parse_typst_html(raw_html)
                results.append(
                    {
                        "ok": True,
                        "rel_source": item["rel_source"],
                        "source": item["source"],
                        "meta": meta,
                        "body_html": body_html,
                        "toc": toc,
                        "extra_styles": extra_styles,
                        "raw_html": "",
                        "deps": shared_deps,
                    }
                )
            return {"ok": True, "results": results}
    finally:
        entry_file.unlink(missing_ok=True)
