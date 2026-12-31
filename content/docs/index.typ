#import "@cianel/core:0.1.0": doc, callout

#show: doc.with(
  title: "Cianel Documentation",
  date: "2026-12-31",
  tags: ("Docs/Overview",),
  summary: "Overview and reading roadmap for Cianel v0.1.0 — a Typst 0.15+ static site engine.",
)

_English · #link("/zh/")[阅读简体中文版本 →]_

Welcome to the official documentation for *Cianel（浅墨）`v0.1.0`* — a lightweight, plugin-extensible engine that unifies your *local knowledge base*, *public blog*, and *nested guide site* using *Typst 0.15+* and Python (`uv`).

Every page renders cleanly as *HTML + MathML + SVG* by default. Need a downloadable handout for a paper note or guide? Opt in per site, folder, or document via `pdf: true` to attach a quiet `↓ PDF` button (see the #link("/docs/slides/paper-note-demo/")[Paper Reading Note Demo]).

#callout(title: "Dual-purpose repository", type: "tip")[
  This site is built from `cianel-template` itself. Click *Use this template* on GitHub to create your own site, then replace `content/docs/` and `content/zh/` with your own writing.
]

== Where to Start

#table(
  columns: (auto, 1fr),
  table.header([Chapter], [What You Will Learn]),
  [#link("/docs/guide/01-getting-started/")[Getting Started & Deployment]],
  [Prerequisites, dual-repo decoupling, local live preview, GitHub Pages, `CNAME` auto URL, and zero-conflict upgrades.],
  [#link("/docs/guide/02-writing-and-typst/")[Writing & Typst Showcase]],
  [All `doc.with(...)` parameters, standalone `page`, nested `_meta.toml`, MathML + `overline`, live Tufted margin notes & captions, callouts, proofs, and selective publishing.],
  [#link("/docs/guide/03-configuration/")[Configuration Reference]],
  [Key-by-key reference for `site.toml` (including `logo`/`handle`, automatic RSS/Atom/Sitemap, config-only fonts, inline theme overrides, and Giscus comments).],
  [#link("/docs/customization/01-theming-and-layout/")[Theming & Responsive Layout]],
  [Symmetric 3-track ultrawide layout, unified multi-level accordion, `qianmo` vs `cactus`, 3D SVG emblem, 3 OKLCH palettes, Jinja2 overlays, and 8 plugin slots.],
  [#link("/docs/customization/02-plugins-and-ecosystem/")[Plugins & Typst Ecosystem]],
  [5-layer `--package-path`, `@cianel/compat:0.1.0`, tested 15-package Universe compatibility matrix, 8-hook `CianelPlugin` API, and 200-page benchmarks.],
  [#link("/docs/customization/03-cli-and-troubleshooting/")[CLI Reference & Troubleshooting]],
  [All 7 commands (`build`, `dev`, `publish`, `new`, `sync-packages`, `cache`, `doctor`), local-vs-public builds, CJK fonts, and FAQ.],
  [#link("/docs/slides/deck-demo/")[Interactive Slide Deck Demo]],
  [4-slide pure-web SVG viewer with left-rail outline, keyboard shortcuts, and Touying HTML fallback.],
  [#link("/docs/slides/paper-note-demo/")[Paper Reading Note Demo]],
  [Live academic citation header, opt-in `↓ PDF` download button, MathML, margin notes, derivation proof, and backlinks.],
)

== Core Design Principles

- *Native Typst, zero Node.js/WASM:* Only `uv` + `jinja2` + `watchfiles` + native `typst >= 0.15.0`. `@preview/*` packages and `.wasm` plugins work natively.
- *One repo, local vault + public site:* Keep private notes under `local_only` or `_meta.toml` (`publish = false`); preview everything in `cianel dev` / `cianel build --local` with `[LOCAL]` badges while shipping only public pages to `_site/`.
- *Opt-in PDF downloads:* Off by default (`[build].pdf = false`); inherit or override `pdf = true` in `_meta.toml` or `pdf: true` on any doc/page/slide to emit a cached `↓ PDF` button.
- *Two clean indexes + instant search:* Chronological #link("/archive/")[Archive], hierarchical #link("/tags/")[Tags], and `Ctrl/Cmd+K` search (Pagefind when installed, built-in `/search-index.json` otherwise).
- *Config-only typography & zero-shift layout:* Every page locks its header, prose, and footer to the same center axis from `1140px` to `2560px+` ultrawide screens.
