"""Built-in `docs` plugin: unified doc, standalone page, recursive folder tree, breadcrumbs, and folder landing pages."""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any

from cianel.engine.html_post import compute_text_metrics
from cianel.models import ContentTypeSpec, FolderMeta, PageRecord, PipelineSpec, VirtualPage
from cianel.plugins.protocol import CianelPlugin, SiteContext

_RESERVED_ROUTES = frozenset({
    "/",
    "/archive/",
    "/tags/",
    "/search-index.json",
    "/rss.xml",
    "/atom.xml",
    "/sitemap.xml",
    "/robots.txt",
})


def _page_sort_key(page: PageRecord) -> tuple[int, int, str]:
    order = page.meta.get("order")
    if isinstance(order, (int, float)):
        return (0, int(order), page.rel_source)
    return (1, 0, page.rel_source)


def _node_sort_key(node: _FolderNode) -> tuple[int, int, str, str]:
    if isinstance(node.order, (int, float)):
        return (0, int(node.order), node.title.lower(), node.path)
    return (1, 0, node.title.lower(), node.path)


@dataclass
class _FolderNode:
    path: str
    title: str
    description: str = ""
    route: str = "/"
    order: int | None = None
    collapsed: bool = False
    generate_index: bool = True
    index_page: PageRecord | None = None
    pages: list[PageRecord] = field(default_factory=list)
    subfolders: list[_FolderNode] = field(default_factory=list)


def _parent_folder(folder_path: str) -> str:
    if "/" not in folder_path:
        return ""
    return folder_path.rsplit("/", 1)[0]


def _resolve_tree_root(folder_path: str, folder_metas: dict[str, FolderMeta]) -> str:
    """Walk upward to the nearest ancestor declaring `tree_root = true` (else top-level folder)."""
    cur = folder_path
    top = folder_path.split("/", 1)[0]
    while cur:
        fm = folder_metas.get(cur)
        if fm is not None and fm.tree_root:
            return cur
        cur = _parent_folder(cur)
    return top


def _make_folder_node(path: str, folder_metas: dict[str, FolderMeta]) -> _FolderNode:
    fm = folder_metas.get(path)
    default_title = path.rsplit("/", 1)[-1]
    return _FolderNode(
        path=path,
        title=(fm.title if (fm and fm.title) else default_title),
        description=(fm.description or "") if fm else "",
        route=f"/{path}/",
        order=fm.order if fm else None,
        collapsed=bool(fm.collapsed) if fm else False,
        generate_index=bool(fm.generate_index) if fm else True,
    )


def _build_folder_nodes(ctx: SiteContext) -> dict[str, _FolderNode]:
    """Assemble sorted recursive folder nodes from published pages and `_meta.toml` manifests."""
    nodes: dict[str, _FolderNode] = {}

    def _ensure_node(folder_path: str) -> _FolderNode:
        if folder_path in nodes:
            return nodes[folder_path]
        node = _make_folder_node(folder_path, ctx.folder_metas)
        nodes[folder_path] = node
        parent = _parent_folder(folder_path)
        if parent:
            parent_node = _ensure_node(parent)
            if node not in parent_node.subfolders:
                parent_node.subfolders.append(node)
        return node

    for p in ctx.pages:
        if p.extra.get("unlisted") or not p.folder_group:
            continue
        is_index = p.source.stem.lower() == "index"
        # Exclude standalone `page` docs from folder trees unless they act as a folder's `index.typ`.
        if p.content_type == "page" and not is_index:
            continue
        node = _ensure_node(p.folder_group)
        if is_index:
            node.index_page = p
            node.route = p.route
            if p.meta.get("title") and not (ctx.folder_metas.get(p.folder_group) and ctx.folder_metas[p.folder_group].title):
                node.title = str(p.meta["title"])
        else:
            node.pages.append(p)

    for node in nodes.values():
        node.pages.sort(key=_page_sort_key)
        node.subfolders.sort(key=_node_sort_key)

    return nodes


def _folder_breadcrumbs(
    folder_path: str,
    nodes: dict[str, _FolderNode],
    include_self_as_current: bool = False,
) -> list[dict[str, Any]]:
    crumbs: list[dict[str, Any]] = [{"title": "Home", "route": "/", "current": False}]
    if not folder_path:
        return crumbs
    parts = folder_path.split("/")
    for i in range(len(parts)):
        anc_path = "/".join(parts[: i + 1])
        node = nodes.get(anc_path)
        label = node.title if node else parts[i]
        is_last = include_self_as_current and (i == len(parts) - 1)
        crumbs.append({"title": label, "route": node.route if node else f"/{anc_path}/", "current": is_last})
    return crumbs


def _resolve_auto_tree(folder_path: str, folder_metas: dict[str, FolderMeta], default: bool) -> bool:
    """Walk upward from `folder_path` for the nearest `_meta.toml` `auto_tree` boolean."""
    cur = folder_path
    while cur:
        fm = folder_metas.get(cur)
        if fm is not None and fm.auto_tree is not None:
            return bool(fm.auto_tree)
        cur = _parent_folder(cur)
    return default


def _serialize_tree(node: _FolderNode, active_route: str) -> dict[str, Any]:
    index_active = (node.index_page is not None or node.generate_index) and node.route == active_route
    page_items = [
        {
            "title": str(p.meta.get("title") or p.source.stem),
            "route": p.route,
            "type": p.content_type,
            "order": p.meta.get("order"),
            "active": p.route == active_route,
        }
        for p in node.pages
    ]
    sub_items = [_serialize_tree(sub, active_route) for sub in node.subfolders]
    contains_active = (
        index_active
        or any(item["active"] for item in page_items)
        or any(sub["contains_active"] for sub in sub_items)
    )
    return {
        "path": node.path,
        "title": node.title,
        "description": node.description,
        "route": node.route,
        "order": node.order,
        "collapsed": node.collapsed,
        "has_index": node.index_page is not None,
        "generate_index": node.generate_index,
        "active": index_active,
        "contains_active": contains_active,
        "pages": page_items,
        "subfolders": sub_items,
    }


def _serialize_children(node: _FolderNode) -> dict[str, Any]:
    return {
        "path": node.path,
        "title": node.title,
        "description": node.description,
        "route": node.route,
        "pages": [
            {
                "title": str(p.meta.get("title") or p.source.stem),
                "route": p.route,
                "date": str(p.meta.get("date") or ""),
                "type": p.content_type,
                "order": p.meta.get("order"),
                "summary": str(p.meta.get("summary") or p.meta.get("tldr") or ""),
            }
            for p in node.pages
        ],
        "subfolders": [_serialize_children(sub) for sub in node.subfolders],
    }


def _dfs_pages(node: _FolderNode) -> list[PageRecord]:
    """Flatten a folder tree in pre-order DFS so Previous/Next links cross subfolder boundaries."""
    out: list[PageRecord] = []
    if node.index_page is not None:
        out.append(node.index_page)
    out.extend(node.pages)
    for sub in node.subfolders:
        out.extend(_dfs_pages(sub))
    return out


class DocsPlugin(CianelPlugin):
    name = "docs"
    priority = 10

    def register_content_types(self, ctx: SiteContext) -> list[ContentTypeSpec]:
        return [
            ContentTypeSpec(
                name="doc",
                extensions=(".typ",),
                pipeline=PipelineSpec(name="html", mode="html"),
                template="doc.html",
                index_in_archive=True,
                index_in_tags=True,
                index_in_search=True,
                index_in_feeds=True,
                typst_pkg="@cianel/core:0.1.0",
            ),
            ContentTypeSpec(
                name="page",
                extensions=(".typ",),
                pipeline=PipelineSpec(name="html", mode="html"),
                template="blank.html",
                index_in_archive=False,
                index_in_tags=False,
                index_in_search=True,
                index_in_feeds=False,
                typst_pkg="@cianel/core:0.1.0",
            ),
        ]

    def _ensure_tree_index(self, ctx: SiteContext) -> dict[str, _FolderNode]:
        if "folder_nodes" not in ctx.shared_data:
            ctx.shared_data["folder_nodes"] = _build_folder_nodes(ctx)
        return ctx.shared_data["folder_nodes"]

    def transform_page(self, ctx: SiteContext, page: PageRecord) -> PageRecord:
        nodes = self._ensure_tree_index(ctx)
        if "reading_minutes" not in page.extra:
            mins, excerpt = compute_text_metrics(page.body_html)
            page.extra["reading_minutes"] = mins
            page.extra.setdefault("plain_excerpt", excerpt)

        # Optional academic citation line (renders only when at least one field is present)
        authors = page.meta.get("authors") or []
        venue = page.meta.get("venue")
        arxiv = page.meta.get("arxiv")
        pdf_url = page.meta.get("pdf_url")
        code_url = page.meta.get("code_url")
        doi = page.meta.get("doi")
        tldr = page.meta.get("tldr")
        if authors or venue or arxiv or pdf_url or code_url or doi or tldr:
            page.extra["citation"] = {
                "authors": authors if isinstance(authors, list) else [str(authors)],
                "venue": venue,
                "year": page.meta.get("year"),
                "arxiv": arxiv,
                "pdf_url": pdf_url,
                "code_url": code_url,
                "doi": doi,
                "tldr": tldr,
                "status": page.meta.get("status"),
            }

        is_index = page.source.stem.lower() == "index"
        page_title = str(page.meta.get("title") or page.source.stem)

        if page.folder_group and (page.content_type != "page" or is_index):
            if is_index:
                page.extra["breadcrumbs"] = _folder_breadcrumbs(
                    page.folder_group, nodes, include_self_as_current=True
                )
            else:
                crumbs = _folder_breadcrumbs(page.folder_group, nodes, include_self_as_current=False)
                crumbs.append({"title": page_title, "route": page.route, "current": True})
                page.extra["breadcrumbs"] = crumbs

        # Recursive folder children listing on custom folder `index.typ` pages
        if is_index and page.folder_group and page.meta.get("show_children") is not False:
            folder_node = nodes.get(page.folder_group)
            if folder_node and (folder_node.pages or folder_node.subfolders):
                page.extra["folder_children"] = _serialize_children(folder_node)

        # Recursive sidebar folder tree + cross-subfolder DFS prev/next
        auto_tree = _resolve_auto_tree(
            page.folder_group,
            ctx.folder_metas,
            bool(self.config.get("auto_tree", True)),
        )
        sidebar_on = page.meta.get("sidebar", True) is not False

        if auto_tree and sidebar_on and page.folder_group and (page.content_type != "page" or is_index):
            root_path = _resolve_tree_root(page.folder_group, ctx.folder_metas)
            root_node = nodes.get(root_path)
            if root_node is not None:
                dfs = _dfs_pages(root_node)
                if dfs or root_node.subfolders:
                    page.extra["folder_tree"] = _serialize_tree(root_node, page.route)
                    idx = next((i for i, s in enumerate(dfs) if s.route == page.route), -1)
                    if idx > 0:
                        prev_p = dfs[idx - 1]
                        page.extra["prev_page"] = {
                            "title": str(prev_p.meta.get("title") or prev_p.source.stem),
                            "route": prev_p.route,
                        }
                    if 0 <= idx < len(dfs) - 1:
                        next_p = dfs[idx + 1]
                        page.extra["next_page"] = {
                            "title": str(next_p.meta.get("title") or next_p.source.stem),
                            "route": next_p.route,
                        }

        return page

    def generate_pages(self, ctx: SiteContext) -> list[VirtualPage]:
        nodes = self._ensure_tree_index(ctx)
        existing_routes = {p.route for p in ctx.pages} | set(_RESERVED_ROUTES)
        generated: list[VirtualPage] = []

        for path in sorted(nodes.keys()):
            node = nodes[path]
            if node.index_page is not None:
                continue
            if not node.generate_index:
                continue
            if not (node.pages or node.subfolders):
                continue
            if node.route in existing_routes:
                continue
            auto_tree = _resolve_auto_tree(
                node.path,
                ctx.folder_metas,
                bool(self.config.get("auto_tree", True)),
            )
            folder_tree = None
            if auto_tree:
                root_node = nodes.get(_resolve_tree_root(node.path, ctx.folder_metas))
                if root_node is not None:
                    folder_tree = _serialize_tree(root_node, node.route)
            generated.append(
                VirtualPage(
                    route=node.route,
                    template="folder.html",
                    context={
                        "title": node.title,
                        "description": node.description,
                        "folder": _serialize_children(node),
                        "folder_tree": folder_tree,
                        "breadcrumbs": _folder_breadcrumbs(node.path, nodes, include_self_as_current=True),
                    },
                )
            )
            existing_routes.add(node.route)

        return generated


def create_plugin(config: dict[str, Any]) -> CianelPlugin:
    return DocsPlugin()
