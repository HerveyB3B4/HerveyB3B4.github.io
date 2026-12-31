#import "@cianel/core:0.1.0": doc
#import "@cianel/compat:0.1.0": compat-frame

#show: doc.with(
  title: "Plugins, Typst Ecosystem & Architecture",
  date: "2026-12-26",
  order: 2,
  tags: ("Docs/Plugins", "Typst"),
  summary: "5-layer Typst package stage, @cianel/compat:0.1.0, 15-package Universe compatibility matrix, CianelPlugin API (setup + 8 build hooks), and 200-page benchmarks.",
)

_English · #link("/zh/customization/02-plugins-and-ecosystem/")[阅读简体中文版本 →]_

Cianel is organized as a lean micro-kernel (`stage → scan → cache & compile → artifacts → plugins → render → post`) with a `CianelPlugin` protocol (`setup` + 8 build hooks) and maximal native compatibility across the Typst package ecosystem.

== 1. Unified 5-Layer Typst `--package-path`

Because the Typst CLI accepts a single `--package-path`, Cianel stages packages incrementally inside `.cianel-cache/packages/` using NTFS junctions (Windows), symlinks (POSIX), or copy fallback (lowest → highest priority):

#figure(
  compat-frame(dark_mode: "frame-bg", inline_div: true)[
    #set text(font: ("Noto Sans SC", "Microsoft YaHei", "DejaVu Sans"), size: 8.5pt, fill: rgb("#302b26"))
    #let layer(n, title, desc, stroke-c) = rect(
      width: 15.8cm,
      height: 0.92cm,
      radius: 3pt,
      fill: rgb("#faf6ed"),
      stroke: 0.8pt + stroke-c,
      inset: (x: 10pt, y: 4pt),
    )[
      #align(horizon)[
        #text(weight: "bold", fill: stroke-c)[L#n] #h(8pt)
        *#title* #h(1fr)
        #text(size: 7.5pt, fill: rgb("#5c534a"))[#desc]
      ]
    ]
    #stack(
      dir: ttb,
      spacing: 4pt,
      layer(5, [Project-local `./packages/`], [highest priority · incl. `.wasm` plugins], rgb("#a43625")),
      layer(4, [Git-fetched `[[typst.local_packages]]`], [synced via `cianel sync-packages`], rgb("#8c5630")),
      layer(3, [Plugin-mounted `@cianel-plugin/*`], [returned by `register_typst_packages`], rgb("#5b6b5c")),
      layer(2, [Built-in `@cianel/core` & `@cianel/compat`], [bundled v0.1.0 macros], rgb("#2f6f62")),
      layer(1, [OS local Typst packages], [lowest priority · `%APPDATA%` / `~/.local/share`], rgb("#6e6558")),
    )
  ],
  caption: [Unified 5-layer package resolution order (`@preview/*` resolves natively via Typst's cache).],
) <fig:pkg-layers>

See @fig:pkg-layers: `@preview/*` packages resolve natively through Typst's official cache with zero extra setup.

_Portable import equivalence:_ When writing documents that should compile standalone outside Cianel, `#import "@preview/cianel:0.1.0": doc, compat-frame` (unified Typst Universe package) exports the same macros as the bundled `#import "@cianel/core:0.1.0": ...` and `#import "@cianel/compat:0.1.0": ...` packages. Note also that in `theme.toml`, declaring `styles = [...]` (or `scripts = [...]`) replaces the inherited list completely via shallow merge, so child themes must list base files (e.g. `core.css`) explicitly when extending `_base`.

== 2. `@cianel/compat:0.1.0` & Tested Universe Matrix

Use `@cianel/compat:0.1.0` helpers when mixing coordinate-based or paged-only packages with HTML export:
- `compat-frame(width:, dark_mode:, inline_div:, caption:)[...]` — wraps vector graphics in `html.frame()` (`dark_mode`: `"auto"` / `"invert-hue"` / `"frame-bg"` / `"preserve"`).
- `wrap-html(fn, dark_mode:)` — wraps a package drawing function (e.g. `cetz.canvas`).
- `compat-inline(...)` / `wrap-inline(fn)` — inline SVG formulas (e.g. `whalogen`).
- `paged-only(rule)` — activates PDF-only decorators (e.g. `codly`) exclusively when exporting `pdf: true`.
- `if-target(html: [...], paged: [...])` — clean dual-target branching.

#table(
  columns: (auto, auto, 1fr),
  table.header([Package], [Mode], [Verified Result (Typst 0.15.1)]),
  [`@preview/mitex:0.2.8`], [Native HTML / WASM], [LaTeX → native MathML],
  [`@preview/physica:0.9.8`], [Native HTML], [Derivatives & Dirac notation → MathML],
  [`@preview/tablem:0.3.0`], [Native HTML], [Markdown table → semantic `<table>`],
  [`@preview/cmarker:0.1.10`], [Native HTML / WASM], [Embedded Markdown → HTML],
  [`@preview/pintorita:0.1.4`], [Native HTML / WASM], [Sequence diagram → embedded vector],
  [`@preview/theorion:0.6.1`], [Native HTML], [Note/tip boxes directly in HTML],
  [`@preview/zebraw:0.6.3`], [Native HTML], [Use `#show: zebraw-init` + `#show: zebraw`],
  [`@preview/cetz:0.5.3`], [`compat-frame`], [2D vector drawings → inline SVG],
  [`@preview/fletcher:0.5.8`], [`compat-frame`], [FSM & flow diagrams → inline SVG],
  [`@preview/lilaq:0.7.0`], [`compat-frame(dark_mode: "frame-bg")`], [Scientific plots → inline SVG],
  [`@preview/zap:0.6.0`], [`compat-frame(dark_mode: "frame-bg")`], [Circuit schematics → inline SVG],
  [`@preview/lovelace:0.3.1`], [`compat-frame(width: 390pt)`], [Pseudocode grids → inline SVG],
  [`@preview/gentle-clues:1.3.3`], [`compat-frame(width: 410pt)`], [Admonition cards → inline SVG],
  [`@preview/whalogen:0.3.0`], [`wrap-inline`], [Inline chemical equations → SVG],
  [`@preview/codly:2.0.0`], [`paged-only(codly)`], [Decorated when `pdf: true`, native code in HTML],
)

== 3. Built-in Plugins (Execution Priority)

#table(
  columns: (auto, auto, 1fr),
  table.header([Priority], [Plugin], [Responsibility]),
  [`10`], [`docs`], [`doc` & `page`, recursive folder trees, breadcrumbs, DFS prev/next, landing pages],
  [`20`], [`slides`], [`slide` type (`touying_html` with SVG fallback) & left-rail `page.toc`],
  [`50`], [`archive`], [`/archive/` plus `[feeds]` RSS 2.0, Atom 1.0, `sitemap.xml`, `robots.txt`],
  [`60`], [`tags`], [`/tags/` & `/tags/<slug>/`, hierarchical tags, inverted-index `related_pages`],
  [`70`], [`search`], [`/search-index.json` and optional Pagefind in `post_build`],
  [`80`], [`backlinks`], [Internal `<a href>` and `[[wiki]]` reverse links],
  [`90`], [`comments`], [Giscus injection via `article_footer_start` (disabled by default)],
)

== 4. Writing Custom Plugins (`setup` + 8 Build Hooks)

Drop any `.py` file into `plugins/` (or distribute via `[project.entry-points."cianel.plugins"]`) exposing `plugin = ...` or `create_plugin(config)`.

Lifecycle: 1 `setup` method (`setup`) + 8 build hooks (`register_typst_packages`, `register_content_types`, `resolve_pipeline`, `before_build`, `transform_page`, `generate_pages`, `inject_slots`, `post_build`).

=== Example A: Slot Injection

```python
from cianel.models import SlotInjection
from cianel.plugins.protocol import CianelPlugin

class ReadingBadgePlugin(CianelPlugin):
    name = "reading_badge"

    def inject_slots(self, ctx, page):
        mins = getattr(page, "extra", {}).get("reading_minutes")
        if not mins:
            return []
        return [SlotInjection(slot="article_header_end", html=f'<span class="tl-meta-line">~{mins} min</span>')]

plugin = ReadingBadgePlugin()
```

=== Example B: Custom Content Type

```python
from cianel.models import ContentTypeSpec
from cianel.plugins.protocol import CianelPlugin

class LabLogPlugin(CianelPlugin):
    name = "lab_log"

    def register_content_types(self, ctx):
        return [ContentTypeSpec(name="lab", template="doc.html", index_in_archive=True, index_in_feeds=False)]

plugin = LabLogPlugin()
```

_(No Python needed for simple types? Declare `[types.lab]` directly in `site.toml`.)_

=== Example C: Mounting a Typst Package

```python
from pathlib import Path
from cianel.models import TypstPackageMount
from cianel.plugins.protocol import CianelPlugin

class MyMacrosPlugin(CianelPlugin):
    name = "my_macros"

    def register_typst_packages(self, ctx):
        return [TypstPackageMount("cianel-plugin", "my-macros", "0.1.0", Path(__file__).parent / "typst")]

plugin = MyMacrosPlugin()
```

Distribute externally via `pyproject.toml`:

```toml
[project.entry-points."cianel.plugins"]
my_plugin = "my_pkg:create_plugin"
```

== 5. Benchmarks (`tests/bench_200_pages.py`)

Measured on *200 synthetic Chinese/English Typst pages* with shared `#import`, display math, and syntax-highlighted code (Typst `0.15.1`, Windows, Python `3.13.9`):

#table(
  columns: (1fr, auto, auto, auto),
  table.header([Scenario], [Wall Time], [Hits / Compiled], [Hit Rate]),
  [Cold build (`--mode bundle`)], [*`1.76s`*], [`0 / 200`], [`0.0%`],
  [Cold build (`--mode parallel`, default)], [*`3.13s`*], [`0 / 200`], [`0.0%`],
  [Warm build (0 edits, default)], [*`0.48s`*], [`200 / 0`], [*`100.0%`*],
  [Incremental build (1 edit, default)], [*`0.55s`*], [`199 / 1`], [*`99.5%`*],
)

Previous: #link("/docs/customization/01-theming-and-layout/")[← Theming & Layout] · Next: #link("/docs/customization/03-cli-and-troubleshooting/")[CLI & Troubleshooting →]
