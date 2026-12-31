#import "@cianel/core:0.1.0": doc, callout, proof, marginnote, hr

#show: doc.with(
  title: "Writing & Typst Showcase",
  date: "2026-12-29",
  order: 2,
  tags: ("Docs/Guide", "Typst"),
  summary: "Complete doc/page/_meta.toml reference alongside live MathML, overline, Tufted margin notes, captions, callouts, and proofs.",
)

_English · #link("/zh/guide/02-writing-and-typst/")[阅读简体中文版本 →]_

Every document in Cianel is standard *Typst 0.15+* source inside `content/`. Web builds emit crisp *HTML + MathML + SVG* by default, and any document, folder, or site can opt into a cached **`↓ PDF`** download button via the 3-level `pdf` cascade (`site.toml` → `_meta.toml` → doc).

== 1. Unified `doc` Type

Essays, tutorials, course logs, and paper reading notes all share one type: `doc` (`post`, `note`, and `paper` are aliases).#footnote[Single-pass metadata extraction emits `<meta name="cianel-meta" ...>` directly inside HTML output, so Cianel never needs a separate `typst query` pass.] Citation fields (`authors`, `venue`, `arxiv`, `tldr`) render a subtle citation line only when provided.

```typst
#import "@cianel/core:0.1.0": doc

#show: doc.with(
  title: "Understanding Scaled Dot-Product Attention",
  date: "2026-12-28",
  tags: ("Papers/NLP", "Math"),
  summary: "Why dividing dot products by sqrt(d_k) stabilizes softmax.",
)
```

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([Parameter], [Default], [Description]),
    [`title`], [`""`], [Document title (`<h1>`, listings, search, RSS)],
    [`date`], [`none`], [`"YYYY-MM-DD"` publish date for Archive and RSS `pubDate`],
    [`updated`], [`none`], [Optional last-updated date shown in the license box],
    [`tags`], [`()`], [Tuple of strings; supports `/` hierarchy (e.g. `"Sys/OS"`)],
    [`summary`], [`none`], [Short summary for listings, search, and feeds],
    [`type`], [`"doc"`], [`"doc"`, `"page"`, `"slide"`, or custom `[types.*]`],
    [`layout`], [`none`], [Override template stem (`"blank"`, `"raw"`, etc.)],
    [`order`], [`none`], [Numeric sort key inside folders and landing pages],
    [`chapter`], [`none`], [Optional chapter metadata stored in `page.meta`],
    [`publish`], [`none`], [Explicit override (`true`/`false`) for `[publish].default_publish`],
    [`draft`], [`false`], [`true` hides from production builds (shown in `cianel dev` / `--local`)],
    [`unlisted`], [`false`], [`true` builds URL but hides from Archive, Tags, Search, Backlinks, and RSS],
    [`pdf`], [`none`], [`true` / `false` overrides `_meta.toml` / `[build].pdf` for the `↓ PDF` download button],
    [`show_children`], [`none`], [On folder `index.typ`, set `false` to hide automatic child listing],
    [`prose_font`], [`none`], [Optional per-page override: `"mono"`, `"sans"`, or `"serif"`],
    [`width`], [`none`], [Optional metadata field exposed in `page.meta`],
    [`toc`], [`true`], [Set `false` to hide the heading outline],
    [`sidebar`], [`true`], [Set `false` to hide the left navigation accordion],
    [`comments`], [`none`], [Set `false` to suppress Giscus on this page],
    [`slug`], [`none`], [Override filename slug in generated route],
    [`route`], [`none`], [Override full URL route (e.g. `"/custom/url/"`)],
    [`authors`, `venue`, `year`, `arxiv`, `pdf_url`, `code_url`, `doi`, `tldr`], [`()` / `none`], [Optional academic citation metadata (shown only when set)],
    [`status`, `event`], [`none`], [Optional reading status or event metadata],
    [`license`], [`none`], [`false` hides box; string or dict overrides site default],
    [`custom_css`, `custom_js`], [`()`], [Extra per-page `<link>` / deferred `<script>` URLs],
    [`extra`], [`(:)`], [Arbitrary dictionary preserved in `page.meta.extra`],
  ),
  caption: [Full `doc.with(...)` parameter contract defined in `@cianel/core:0.1.0`.],
) <tbl:doc-params>

See @tbl:doc-params — hover over that cross-reference in the `qianmo` theme to inspect the inline ScholarPhi-style preview popover without losing your reading position.

== 2. Standalone Custom `page`

Use `page` for `/about/`, links, CV, or navigation hubs. It renders with `blank.html` (no left rail, no TOC) and stays out of `/archive/`, `/tags/`, and RSS feeds:

```typst
#import "@cianel/core:0.1.0": page
#show: page.with(title: "Links", date: "2026-12-31", license: false)
```

== 3. Nested Folders & `_meta.toml`

Place `_meta.toml` inside any subdirectory under `content/` to control sorting, display titles, and sidebar tree boundaries:

#table(
  columns: (auto, auto, auto, 1fr),
  table.header([Key], [Type], [Default], [Description]),
  [`title`], [string], [folder name], [Display label in breadcrumbs, accordion, and landing pages],
  [`description`], [string], [`""`], [Subtitle shown on folder landing pages],
  [`order`], [int], [`none`], [Numeric sort key among sibling folders],
  [`auto_tree`], [bool], [plugin default], [Show/hide left accordion for docs inside this folder],
  [`tree_root`], [bool], [`false`], [Start an independent sidebar tree at this folder (used by `/docs/` and `/zh/`)],
  [`collapsed`], [bool], [`false`], [Collapse branch by default when inactive],
  [`generate_index`], [bool], [`true`], [Auto-emit `folder.html` when `index.typ` is absent],
  [`publish`], [bool], [inherits], [Set `false` to keep a folder local-only (overridable per child/doc)],
  [`pdf`], [bool], [inherits], [Set `true` to enable `↓ PDF` download button for all docs in folder],
)

Folders with `index.typ` append recursive child listings beneath the prose (`show_children: false` opts out). Cross-subfolder DFS *Prev / Next* links are generated automatically.

== 4. Native MathML & `overline`

Inline math ($alpha + beta = gamma$) and display equations compile straight to browser MathML — no KaTeX or MathJax JavaScript required. Typst 0.15's MathML exporter skips `math.overline`, so `@cianel/core:0.1.0` automatically rewrites it into a stretched CSS overbar:

$ overline(A + B) = overline(A) dot overline(B), quad f(x) = cases(1 & "if" x = 0, (sin x) / x & "otherwise") $

Matrices and vectors render natively too:

$ bold(A) = mat(1, 2; 3, 4), quad det(bold(A)) = 1 dot 4 - 2 dot 3 = -2 $

== 5. Tufted Margin Notes & Captions

On wide screens (`>= 1140px`), footnotes, `#marginnote`, and figure/table captions float cleanly into the symmetric right rail without shifting the center prose column.#footnote[
  Multi-paragraph footnotes stay aligned cleanly with their reference mark.

  On narrow screens (`< 1140px`), this note collapses behind the clickable superscript pill right next to the sentence.
] You can also attach an unnumbered remark with `#marginnote[...]`#marginnote[Unnumbered right-margin note — rendered inline on mobile and as a footnote in exported PDFs.] right inside any paragraph.

*Fallback safety:* Footnotes placed inside a `<table>` or `<figcaption>`, or containing nested block elements (`ul`, `ol`, `pre`, `table`, `blockquote`, `figure`, `div`), remain safely in the bottom `<section role="doc-endnotes">` section. Set `margin_notes = false` under `[theme]` in `site.toml` to keep classic bottom endnotes everywhere.

== 6. Callouts, Collapsible Proofs & Dividers

#callout(title: "Note", type: "note")[Default subtle accent left border (`type: "note"`).]
#callout(title: "Tip", type: "tip")[Warm muted border (`type: "tip"`).]
#callout(title: "Warning", type: "warn")[Link-colored border (`type: "warn"`).]

#proof(title: "Show derivation (interactive <details> in HTML)")[
  On the web, `#proof` renders as an accessible collapsible `<details>` block. When exported with `pdf: true`, it expands automatically into a crisp bordered box.
]

The horizontal divider below comes straight from `#line(length: 100%)` (or `#hr()`), while `#line` inside `#compat-frame` remains a vector SVG line:

#line(length: 100%)

== 7. Bibliographies & Internal Backlinks

Standard Typst `#bibliography("refs.bib", title: "References")` works directly with `@citekey` citations. Any internal link — such as our #link("/docs/slides/paper-note-demo/")[Paper Reading Note Demo] — automatically populates *Linked from* backlinks on the target page via `[plugins.backlinks]`.

== 8. Local Vault vs Public Site & Opt-In PDFs

One repository serves simultaneously as your **local knowledge base**, **blog**, and **guide site** via two symmetric 3-level cascades:

- *Visibility (`publish`):* `site.toml` (`default_publish`, `local_only`) → nearest `_meta.toml` (`publish = true/false`) → doc (`publish: true/false`, `draft: true`).
  - `cianel build` publishes only public docs into `_site/`.
  - `cianel dev` (and `cianel build --local`) previews everything locally with `[LOCAL]` / `[DRAFT]` badges.
  - Keep sensitive local `.typ` sources off a public GitHub repo by uncommenting `content/local/` in `.gitignore` (still fully searchable in `cianel dev`).
  - Hard scan-ignores (such as `**/assets/**`) live in `.cianelignore` / `[publish].exclude`.
- *PDF download (`pdf`):* `site.toml` (`[build].pdf = false`) → nearest `_meta.toml` (`pdf = true/false`) → doc/slide (`pdf: true/false`). Turning `pdf: false` removes the button and prunes the old `.pdf` from `_site/` automatically.
- *Unlisted pages:* `unlisted: true` emits a direct URL omitted from Archive, Tags, Search, Backlinks, and RSS.
- *Dependency-aware commits:* `cianel publish` compiles targets, follows Typst `--deps`, and stages only related assets:

```bash
uv run cianel publish content/writing/my-note.typ --mark-published --dry-run
uv run cianel publish content/writing/my-note.typ --mark-published -m "publish: my-note" --push
```

Previous: #link("/docs/guide/01-getting-started/")[← Getting Started] · Next: #link("/docs/guide/03-configuration/")[Configuration Reference →]
