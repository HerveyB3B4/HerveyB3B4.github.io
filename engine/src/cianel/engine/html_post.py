"""Pure HTML parsing, DOM post-processing, sidenote pairing, and TOC tree construction."""

from __future__ import annotations

import html as html_lib
import json
import re
from html.parser import HTMLParser
from typing import Any

from cianel.text import slugify_heading

# --- Regex groups used by single-pass HTML post-processing ---
# Headings (h2-h4) for deterministic anchor IDs and nested TOC extraction.
_TYPST_MATHML_MARKERS = ("mtable.multiline-equation", "math-style: compact")
_HEADING_OPEN_RE = re.compile(r"<h([2-4])([^>]*)>(.*?)</h\1>", re.DOTALL | re.IGNORECASE)
_TAG_STRIP_RE = re.compile(r"<[^>]+>")
# Tables & figures/captions for scroll wrapping and right-float caption hoisting.
_TABLE_RE = re.compile(r"<table\b[^>]*>.*?</table>", re.DOTALL | re.IGNORECASE)
_FIGURE_TAG_RE = re.compile(r"<(/?)figure\b[^>]*>", re.IGNORECASE)
_FIGCAPTION_TAG_RE = re.compile(r"<(/?)figcaption\b[^>]*>", re.IGNORECASE)
# Typst endnotes section, list items, backlink markers, and block-level safety check.
_ENDNOTES_RE = re.compile(
    r'(<section\b[^>]*\brole="doc-endnotes"[^>]*>)(.*?)(</section>)',
    re.DOTALL | re.IGNORECASE,
)
_LI_ITEM_RE = re.compile(r'(<li\b[^>]*\bid="([^"]+)"[^>]*>)(.*?)(</li>)', re.DOTALL | re.IGNORECASE)
_BACKLINK_RE = re.compile(r'^\s*<sup\b[^>]*\brole="doc-backlink"[^>]*>.*?</sup>\s*', re.DOTALL | re.IGNORECASE)
_P_BLOCK_RE = re.compile(r"<p\b[^>]*>(.*?)</p>", re.DOTALL | re.IGNORECASE)
_NON_P_BLOCK_RE = re.compile(r"<(?:ul|ol|pre|table|blockquote|figure|div)\b", re.IGNORECASE)
# Single-pass scanner tracking <table>/<figcaption> nesting depth alongside footnote refs.
_NOTEREF_OR_CTX_RE = re.compile(
    r'(?P<open_ctx><(?:table|figcaption)\b[^>]*>)'
    r'|(?P<close_ctx></(?:table|figcaption)>)'
    r'|(?P<noteref><sup\b(?P<attrs>[^>]*\brole="doc-noteref"[^>]*)>\s*<a\b[^>]*\bhref="#(?P<target>[^"]+)"[^>]*>(?P<num>.*?)</a>\s*</sup>)',
    re.DOTALL | re.IGNORECASE,
)
# Whitespace, CJK ideographs, and Latin tokens for reading-time estimation.
_WS_RE = re.compile(r"\s+")
_CJK_RE = re.compile(r"[\u4e00-\u9fff]")
_WORD_RE = re.compile(r"[A-Za-z0-9_]+")
_ID_ATTR_RE = re.compile(r'\bid="([^"]+)"', re.IGNORECASE)
_CLASS_ATTR_RE = re.compile(r'\bclass="([^"]*)"', re.IGNORECASE)
_LIST_META_KEYS = ("tags", "authors", "custom_css", "custom_js")


class _TypstHTMLParser(HTMLParser):
    """Extract cianel-meta JSON, extra <style> blocks, and <body> inner HTML."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.meta: dict[str, Any] = {}
        self.extra_styles: list[str] = []
        self.body_parts: list[str] = []
        self._in_style = False
        self._style_buf: list[str] = []
        self._in_body = False
        self._body_depth = 0

    def _handle_meta_tag(self, attr_map: dict[str, str]) -> bool:
        if attr_map.get("name") != "cianel-meta":
            return False
        raw = attr_map.get("content", "")
        try:
            parsed = json.loads(raw)
            if isinstance(parsed, dict):
                self.meta = parsed
        except json.JSONDecodeError:
            pass
        return True

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        t = tag.lower()
        attr_map = {k.lower(): (v or "") for k, v in attrs}

        if self._handle_meta_tag(attr_map):
            return

        if t == "style" and not self._in_body:
            self._in_style = True
            self._style_buf = []
            return

        if t == "body":
            if not self._in_body:
                self._in_body = True
                self._body_depth = 1
            else:
                self._body_depth += 1
            return

        if self._in_body:
            self.body_parts.append(self._format_starttag(tag, attrs, self_closing=False))

    def handle_startendtag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attr_map = {k.lower(): (v or "") for k, v in attrs}
        if self._handle_meta_tag(attr_map):
            return
        if self._in_body:
            self.body_parts.append(self._format_starttag(tag, attrs, self_closing=True))

    def handle_endtag(self, tag: str) -> None:
        t = tag.lower()
        if t == "style" and self._in_style:
            css = "".join(self._style_buf).strip()
            self._in_style = False
            self._style_buf = []
            if css and not all(m in css for m in _TYPST_MATHML_MARKERS):
                self.extra_styles.append(css)
            return

        if t == "body" and self._in_body:
            self._body_depth -= 1
            if self._body_depth <= 0:
                self._in_body = False
            return

        if self._in_body:
            self.body_parts.append(f"</{tag}>")

    def handle_data(self, data: str) -> None:
        if self._in_style:
            self._style_buf.append(data)
        elif self._in_body:
            self.body_parts.append(html_lib.escape(data, quote=False))

    def handle_entityref(self, name: str) -> None:
        if self._in_style:
            self._style_buf.append(f"&{name};")
        elif self._in_body:
            self.body_parts.append(f"&{name};")

    def handle_charref(self, name: str) -> None:
        if self._in_style:
            self._style_buf.append(f"&#{name};")
        elif self._in_body:
            self.body_parts.append(f"&#{name};")

    @staticmethod
    def _format_starttag(tag: str, attrs: list[tuple[str, str | None]], self_closing: bool) -> str:
        rendered = []
        for k, v in attrs:
            if v is None:
                rendered.append(k)
            else:
                rendered.append(f'{k}="{html_lib.escape(v, quote=True)}"')
        attr_str = (" " + " ".join(rendered)) if rendered else ""
        return f"<{tag}{attr_str}/>" if self_closing else f"<{tag}{attr_str}>"


def extract_toc_and_ids(body_html: str) -> tuple[str, list[dict[str, Any]]]:
    """Ensure h2-h4 headings have deterministic unique id attributes and return flat TOC entries."""
    seen: dict[str, int] = {}
    toc: list[dict[str, Any]] = []

    def _replace(match: re.Match[str]) -> str:
        level = int(match.group(1))
        attrs = match.group(2)
        inner = match.group(3)
        plain = html_lib.unescape(_TAG_STRIP_RE.sub("", inner)).strip()
        if not plain:
            return match.group(0)
        id_match = re.search(r'\bid="([^"]+)"', attrs)
        if id_match:
            hid = id_match.group(1)
        else:
            hid = slugify_heading(plain, seen)
            attrs = f'{attrs} id="{html_lib.escape(hid, quote=True)}"'
        toc.append({"level": level, "id": hid, "text": plain})
        return f"<h{level}{attrs}>{inner}</h{level}>"

    updated = _HEADING_OPEN_RE.sub(_replace, body_html)
    return updated, toc


def build_toc_tree(toc: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """Convert flat h2-h4 TOC list into a nested tree using a monotonic level stack."""
    roots: list[dict[str, Any]] = []
    stack: list[dict[str, Any]] = []
    for entry in toc:
        node: dict[str, Any] = {
            "level": int(entry.get("level", 2)),
            "id": str(entry.get("id", "")),
            "text": str(entry.get("text", "")),
            "children": [],
        }
        while stack and stack[-1]["level"] >= node["level"]:
            stack.pop()
        if stack:
            stack[-1]["children"].append(node)
        else:
            roots.append(node)
        stack.append(node)
    return roots


def _add_html_class(open_tag: str, cls: str) -> str:
    m = _CLASS_ATTR_RE.search(open_tag)
    if m:
        existing = m.group(1).split()
        if cls not in existing:
            existing.append(cls)
        return open_tag[: m.start(1)] + " ".join(existing) + open_tag[m.end(1) :]
    return open_tag[:-1] + f' class="{cls}">'


def wrap_tables(body_html: str) -> str:
    """Wrap tables in a horizontal scroll container so true display:table widths stay intact."""
    return _TABLE_RE.sub(lambda m: f'<div class="tl-table-wrap">{m.group(0)}</div>', body_html)


def promote_figure_captions(body_html: str) -> str:
    """Move each figure's direct <figcaption> before its body so CSS right-floats align at figure top."""
    if "<figcaption" not in body_html.lower():
        return body_html

    def _transform_inner(inner: str) -> str:
        # Track nested <figure> depth so only this figure's direct <figcaption> is hoisted to the top.
        depth = 0
        pos = 0
        out: list[str] = []
        direct_caption: str | None = None
        while pos < len(inner):
            m_fig = _FIGURE_TAG_RE.search(inner, pos)
            m_cap = _FIGCAPTION_TAG_RE.search(inner, pos)
            if m_cap and (not m_fig or m_cap.start() < m_fig.start()):
                if depth == 0 and m_cap.group(1) == "":
                    cap_end_m = _FIGCAPTION_TAG_RE.search(inner, m_cap.end())
                    if cap_end_m and cap_end_m.group(1) == "/":
                        out.append(inner[pos : m_cap.start()])
                        if direct_caption is None:
                            direct_caption = inner[m_cap.start() : cap_end_m.end()]
                        else:
                            out.append(inner[m_cap.start() : cap_end_m.end()])
                        pos = cap_end_m.end()
                        continue
                out.append(inner[pos : m_cap.end()])
                pos = m_cap.end()
            elif m_fig:
                out.append(inner[pos : m_fig.end()])
                depth += -1 if m_fig.group(1) == "/" else 1
                pos = m_fig.end()
            else:
                out.append(inner[pos:])
                break
        if direct_caption is None:
            return inner
        return direct_caption + "".join(out)

    result: list[str] = []
    pos = 0
    while pos < len(body_html):
        m_open = _FIGURE_TAG_RE.search(body_html, pos)
        if not m_open or m_open.group(1) == "/":
            result.append(body_html[pos:])
            break
        result.append(body_html[pos : m_open.end()])
        depth = 1
        scan_pos = m_open.end()
        m_close = None
        while depth > 0:
            nxt = _FIGURE_TAG_RE.search(body_html, scan_pos)
            if not nxt:
                break
            depth += -1 if nxt.group(1) == "/" else 1
            scan_pos = nxt.end()
            if depth == 0:
                m_close = nxt
        if m_close is None:
            result.append(body_html[m_open.end() :])
            break
        inner = body_html[m_open.end() : m_close.start()]
        inner = promote_figure_captions(inner)
        result.append(_transform_inner(inner))
        result.append(m_close.group(0))
        pos = m_close.end()
    return "".join(result)


def _inline_footnote_body(raw_li_inner: str) -> str | None:
    """Convert a footnote <li> body to phrasing-safe HTML for <span class="tl-sidenote">.

    Notes containing block elements (ul/ol/pre/table/blockquote/figure/div) return None so
    they safely stay in the bottom doc-endnotes section instead of breaking HTML5 phrasing rules.
    """
    if _NON_P_BLOCK_RE.search(raw_li_inner):
        return None
    cleaned = raw_li_inner.strip()
    if _P_BLOCK_RE.search(cleaned):
        parts: list[str] = []
        for idx, pm in enumerate(_P_BLOCK_RE.finditer(cleaned)):
            seg = pm.group(1)
            if idx == 0:
                seg = _BACKLINK_RE.sub("", seg, count=1)
            seg = seg.strip()
            if seg:
                # Wrap multi-paragraph footnotes as phrasing-safe <span> lines (not <p>).
                parts.append(f'<span class="tl-sidenote-p">{seg}</span>')
        return "".join(parts) if parts else None
    cleaned = _BACKLINK_RE.sub("", cleaned, count=1).strip()
    return cleaned or None


def attach_sidenotes(body_html: str) -> str:
    """Pair Typst endnotes with inline phrasing-safe <span class="tl-sidenote"> elements."""
    end_match = _ENDNOTES_RE.search(body_html)
    if not end_match:
        return body_html

    end_open, end_inner, end_close = end_match.group(1), end_match.group(2), end_match.group(3)
    notes: dict[str, str] = {}
    li_ids: list[str] = []
    for lm in _LI_ITEM_RE.finditer(end_inner):
        note_id = lm.group(2)
        li_ids.append(note_id)
        inlined_html = _inline_footnote_body(lm.group(3))
        if inlined_html is not None:
            notes[note_id] = inlined_html

    if not notes:
        return body_html

    inlined_ids: set[str] = set()
    ctx_depth = 0
    before = body_html[: end_match.start()]
    after = body_html[end_match.end() :]

    def _inject(m: re.Match[str]) -> str:
        nonlocal ctx_depth
        # Leave footnotes inside <table> or <figcaption> in the bottom endnotes list.
        if m.group("open_ctx"):
            ctx_depth += 1
            return m.group(0)
        if m.group("close_ctx"):
            ctx_depth = max(0, ctx_depth - 1)
            return m.group(0)
        target_id = m.group("target")
        if ctx_depth > 0 or target_id not in notes or target_id in inlined_ids:
            return m.group(0)
        attrs = m.group("attrs")
        id_m = _ID_ATTR_RE.search(attrs)
        ref_id = id_m.group(1) if id_m else f"ref-{target_id}"
        num_plain = html_lib.unescape(_TAG_STRIP_RE.sub("", m.group("num"))).strip()
        sn_id = f"tl-sn-{target_id}"
        inlined_ids.add(target_id)
        sup_open = f'<sup{attrs} data-sidenote="{html_lib.escape(sn_id, quote=True)}">'
        sidenote = (
            f'<span class="tl-sidenote" id="{html_lib.escape(sn_id, quote=True)}" role="note">'
            f'<a class="tl-sidenote-num" href="#{html_lib.escape(ref_id, quote=True)}" '
            f'aria-label="Back to reference {html_lib.escape(num_plain, quote=True)}">'
            f'{html_lib.escape(num_plain, quote=False)}</a> '
            f"{notes[target_id]}</span>"
        )
        return f'{sup_open}<a href="#{html_lib.escape(target_id, quote=True)}">{m.group("num")}</a></sup>{sidenote}'

    new_before = _NOTEREF_OR_CTX_RE.sub(_inject, before)
    if not inlined_ids:
        return body_html

    def _mark_li(lm: re.Match[str]) -> str:
        # Mark inlined endnote items so CSS hides them when JS sidenotes are active (kept visible in print).
        if lm.group(2) in inlined_ids:
            return f'{_add_html_class(lm.group(1), "tl-endnote-inlined")}{lm.group(3)}{lm.group(4)}'
        return lm.group(0)

    new_end_inner = _LI_ITEM_RE.sub(_mark_li, end_inner)
    new_end_open = (
        _add_html_class(end_open, "tl-endnotes-all-inlined")
        if li_ids and set(li_ids).issubset(inlined_ids)
        else end_open
    )
    return f"{new_before}{new_end_open}{new_end_inner}{end_close}{after}"


def compute_text_metrics(body_html: str, max_excerpt: int = 400) -> tuple[int, str]:
    """Return (reading_minutes, plain_excerpt) stripped once from compiled HTML."""
    plain = _WS_RE.sub(" ", _TAG_STRIP_RE.sub(" ", body_html)).strip()
    cjk_chars = len(_CJK_RE.findall(plain))
    words = len(_WORD_RE.findall(plain))
    minutes = max(1, round((cjk_chars / 350.0) + (words / 220.0)))
    return minutes, plain[:max_excerpt]


def _normalize_meta(meta: dict[str, Any]) -> dict[str, Any]:
    """Coerce accidental single-string list fields (e.g. Typst `tags: ("Math")`) into 1-element lists."""
    for key in _LIST_META_KEYS:
        val = meta.get(key)
        if isinstance(val, str):
            meta[key] = [val] if val.strip() else []
    return meta


def parse_typst_html(raw_html: str) -> tuple[dict[str, Any], str, list[dict[str, Any]], list[str]]:
    """Parse Typst 0.15 HTML output into (meta, body_html, toc, extra_styles)."""
    parser = _TypstHTMLParser()
    parser.feed(raw_html)
    parser.close()
    body_raw = "".join(parser.body_parts).strip()
    body_with_ids, toc = extract_toc_and_ids(body_raw)
    body_with_tables = wrap_tables(body_with_ids)
    body_with_captions = promote_figure_captions(body_with_tables)
    body_final = attach_sidenotes(body_with_captions)
    return _normalize_meta(parser.meta), body_final, toc, parser.extra_styles
