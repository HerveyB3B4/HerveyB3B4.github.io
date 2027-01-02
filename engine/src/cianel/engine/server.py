"""Single-command dev server with watchfiles incremental rebuilds and SSE live reload."""

from __future__ import annotations

import functools
import http.server
import queue
import socketserver
import threading
import time
import webbrowser
from pathlib import Path
from typing import Any

from watchfiles import watch

from cianel.engine.builder import SiteBuilder
from cianel.theme.renderer import ThemeRenderer


class _Broadcaster:
    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._clients: list[queue.Queue[str]] = []

    def subscribe(self) -> queue.Queue[str]:
        q: queue.Queue[str] = queue.Queue()
        with self._lock:
            self._clients.append(q)
        return q

    def unsubscribe(self, q: queue.Queue[str]) -> None:
        with self._lock:
            if q in self._clients:
                self._clients.remove(q)

    def send(self, event: str) -> None:
        with self._lock:
            for q in list(self._clients):
                q.put(event)


def _make_handler(out_dir: Path, broadcaster: _Broadcaster) -> type[http.server.SimpleHTTPRequestHandler]:
    class DevHandler(http.server.SimpleHTTPRequestHandler):
        def do_GET(self) -> None:  # noqa: N802
            if self.path.startswith("/__cianel_events"):
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream")
                self.send_header("Cache-Control", "no-cache")
                self.send_header("Connection", "keep-alive")
                self.end_headers()
                q = broadcaster.subscribe()
                try:
                    self.wfile.write(b": connected\n\n")
                    self.wfile.flush()
                    while True:
                        try:
                            msg = q.get(timeout=15)
                            self.wfile.write(f"data: {msg}\n\n".encode("utf-8"))
                            self.wfile.flush()
                        except queue.Empty:
                            self.wfile.write(b": ping\n\n")
                            self.wfile.flush()
                except (BrokenPipeError, ConnectionResetError, OSError):
                    pass
                finally:
                    broadcaster.unsubscribe(q)
                return
            super().do_GET()

        def send_error(self, code: int, message: str | None = None, explain: str | None = None) -> None:
            if code == 404:
                custom = out_dir / "404.html"
                if custom.is_file():
                    body = custom.read_bytes()
                    self.send_response(404)
                    self.send_header("Content-Type", "text/html; charset=utf-8")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    if self.command != "HEAD":
                        self.wfile.write(body)
                    return
            super().send_error(code, message, explain)

        def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
            return

    return functools.partial(DevHandler, directory=str(out_dir))  # type: ignore[return-value]


class _ThreadedHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


def run_dev_server(
    root: Path,
    host: str = "127.0.0.1",
    port: int = 4173,
    with_search: bool = False,
    open_browser: bool = False,
) -> None:
    """Build initially, serve _site/ with SSE live reload, and watch source directories."""
    builder = SiteBuilder(root, is_dev=True)
    stats = builder.build(
        with_drafts=True,
        with_search_in_dev=with_search,
    )
    print(
        f"[cianel] initial build: {stats.total_published} pages "
        f"({stats.cache_hits} cached, {stats.compiled} compiled, {stats.total_ms:.0f}ms)"
    )
    for err in stats.errors:
        print(f"[cianel] error: {err}")

    broadcaster = _Broadcaster()
    server: _ThreadedHTTPServer | None = None
    actual_port = port
    for candidate in range(port, port + 20):
        try:
            server = _ThreadedHTTPServer((host, candidate), _make_handler(builder.out_dir, broadcaster))
            actual_port = candidate
            break
        except OSError:
            continue
    if server is None:
        raise RuntimeError(f"Could not bind dev server starting at {host}:{port}")

    url = f"http://{host}:{actual_port}/"
    print(f"[cianel] serving {builder.out_dir} at {url} (Ctrl+C to stop)")

    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    if open_browser:
        webbrowser.open(url)

    watch_targets = [
        p
        for p in (
            builder.content_dir,
            root / "themes",
            root / "plugins",
            root / "packages",
            root / "site.toml",
            root / ".cianelignore",
        )
        if p.exists()
    ]

    try:
        for changes in watch(*watch_targets):
            changed_paths = [Path(p).resolve() for _, p in changes]
            # Ignore build/cache output noise
            changed_paths = [
                p
                for p in changed_paths
                if builder.out_dir not in p.parents and builder.cache_dir not in p.parents
            ]
            if not changed_paths:
                continue

            t0 = time.perf_counter()
            try:
                css_only = all(p.suffix.lower() == ".css" for p in changed_paths)
                if css_only:
                    renderer = ThemeRenderer(root, builder.config, is_dev=True)
                    renderer.copy_assets(builder.out_dir)
                    broadcaster.send("css")
                    print(f"[cianel] css hot-reload ({(time.perf_counter() - t0) * 1000:.0f}ms)")
                    continue

                affected = builder.dep_graph.affected_pages(changed_paths, builder.content_dir)
                s = builder.build(
                    with_drafts=True,
                    with_search_in_dev=with_search,
                )
                dt = (time.perf_counter() - t0) * 1000
                label = f"{len(affected)} affected" if affected else "full refresh"
                print(f"[cianel] rebuilt ({label}, {s.compiled} compiled, {s.cache_hits} cached, {dt:.0f}ms)")
                for err in s.errors:
                    print(f"[cianel] error: {err}")
                broadcaster.send("reload")
            except Exception as exc:
                print(f"[cianel] rebuild error (dev server still running): {exc}")
    except KeyboardInterrupt:
        print("\n[cianel] stopped.")
    finally:
        server.shutdown()
        server.server_close()
