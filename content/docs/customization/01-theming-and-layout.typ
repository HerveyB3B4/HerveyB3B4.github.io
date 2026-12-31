#import "@cianel/core:0.1.0": doc, callout

#show: doc.with(
  title: "Theming & Responsive Layout",
  date: "2026-12-27",
  order: 1,
  tags: ("Docs/Theme",),
  summary: "Symmetric 3-track fluid layout, unified accordion navigation, qianmo vs cactus, 3D SVG emblem, OKLCH palettes, and Jinja2 overlays.",
)

_English · #link("/zh/customization/01-theming-and-layout/")[阅读简体中文版本 →]_

Cianel uses *declarative theme inheritance* over a single shared base (`themes/_base/`):

- *`qianmo`（浅墨, default）* — HCI & academic reading theme extending `_base` with APCA-calibrated warm xuan-paper light/dark tokens, reading progress bar, zero-shift Focus mode (`Z`), ScholarPhi/alphaXiv contextual reference previews, code copy buttons, and clickable heading `#` anchors.
- *`cactus`* — classic thin child theme extending `_base` with the original Astro Cactus warm-paper palette and compact heading rhythm.

== 1. Symmetric 3-Track Center-Locked Layout

Every page type — home, archive, tags, standalone `page`, essay, doc, and slide deck — aligns its header, center column, and footer to one exact center axis. Adding margin notes or a left navigation rail *never* shifts prose horizontally:

#table(
  columns: (auto, 1fr, 1fr),
  table.header([Viewport], [Geometry], [Navigation & Margin Notes]),
  [`< 1140px`], [Single center column (`max-width: var(--stage-w)`)], [Collapsible accordion drawer above content; footnotes fold into tap pills; captions centered below figures],
  [`>= 1140px`], [Symmetric 3-track grid (`--rail-w | --stage-w | --rail-w`), fluid `clamp()` scaling to `2560px+`], [Sticky left accordion (folder tree + nested `h2`–`h4` TOC); right rail reserved solely for footnotes, `#marginnote`, and captions],
)

*Zero-shift Focus mode (`Z`):* Hides peripheral header chrome and fades `.tl-rail-left` via `opacity: 0; visibility: hidden; pointer-events: none` (never `display: none`), keeping the prose column locked in place to `0.00px`.

== 2. Unified Multi-Level Accordion & Shortcuts

`nav_accordion.html` merges collection folders and nested `h2`–`h4` heading outlines into one `<aside class="tl-rail-left">` accordion. Dense docs (`> 12` headings) auto-collapse inactive branches while ScrollSpy expands the active section. Clicking a heading link inside `<summary>` stops click propagation so navigation never closes its parent group.

#table(
  columns: (auto, 1fr),
  table.header([Shortcut], [Action]),
  [`Ctrl/Cmd + K`], [Open global search dialog],
  [`Z`], [Toggle zero-shift Focus (Zen) mode],
  [`←` / `→` / `Space`], [Navigate slide deck pages],
  [`Home` / `End`], [Jump to first / last slide],
  [`F`], [Toggle slide deck fullscreen],
  [`Esc`], [Dismiss search modal, popover, or mobile drawer],
)

== 3. 3D Isometric SVG Brand Emblem & Custom Avatar

By default, Cianel renders a crisp pure-code isometric 3D C-prism + layered folio slab + floating seal cube (`partials/logo.html`), matched by an auto light/dark `favicon.svg`. To swap in your own avatar/logo and user ID with zero CSS edits:

```toml
[site]
logo = "/assets/avatar.png"   # Replaces default 3D SVG emblem (or keep "" for default)
handle = "@zhw31"             # Subtle monospace ID pill beside the site title
```

== 4. Three Customization Levels

=== Level 1a: Inline Overrides in `site.toml`

Override colors, fonts, or fluid geometry right inside `site.toml` (injected in `<style id="cianel-config-theme">`):

```toml
[theme.colors.light]
accent = "oklch(55.27% 0.195 19.06)"
link = "oklch(55.44% 0.0431 185.69)"

[theme.layout]
stage_width = "48rem"
rail_width = "16rem"
rail_gap = "2.25rem"
prose_line_height = "1.82"
```

=== Level 1b: Ready-to-Use OKLCH Palettes (`themes/override/override.css`)

*`qianmo` — Warm Xuan Paper & Cinnabar (default built-in):*
```css
:root {
  --color-global-bg: oklch(97.3% 0.009 84);
  --color-global-text: oklch(22.5% 0.012 60);
  --color-muted: oklch(44.5% 0.014 64);
  --color-link: oklch(44% 0.135 27);
  --color-accent: oklch(47.5% 0.165 26);
  --color-accent-2: oklch(17% 0.012 55);
  --color-quote: oklch(41% 0.085 42);
}
html[data-theme="dark"] {
  --color-global-bg: oklch(19.2% 0.007 72);
  --color-global-text: oklch(89% 0.011 85);
  --color-muted: oklch(71% 0.013 80);
  --color-link: oklch(77% 0.115 58);
  --color-accent: oklch(77% 0.135 70);
  --color-accent-2: oklch(95.5% 0.009 85);
  --color-quote: oklch(83% 0.085 85);
}
```

*Classic Astro Cactus (Crimson / Mint):*
```css
:root {
  --color-global-bg: oklch(98.48% 0 0);
  --color-global-text: oklch(26.99% 0.0096 235.05);
  --color-muted: oklch(44.6% 0.03 256.802);
  --color-link: oklch(55.44% 0.0431 185.69);
  --color-accent: oklch(55.27% 0.195 19.06);
  --color-accent-2: oklch(18.15% 0 0);
  --color-quote: oklch(55.27% 0.195 19.06);
}
html[data-theme="dark"] {
  --color-global-bg: oklch(23.64% 0.0045 248);
  --color-global-text: oklch(83.54% 0 264);
  --color-muted: oklch(70.7% 0.022 261.325);
  --color-link: oklch(70.44% 0.1133 349);
  --color-accent: oklch(70.91% 0.1415 163.7);
  --color-accent-2: oklch(94.66% 0 0);
  --color-quote: oklch(94.8% 0.106 136.49);
}
```

*Slate Ink (Cool Academic Monochrome):*
```css
:root {
  --color-global-bg: oklch(97.8% 0.004 250);
  --color-global-text: oklch(22% 0.015 250);
  --color-muted: oklch(50% 0.015 250);
  --color-link: oklch(45% 0.12 245);
  --color-accent: oklch(42% 0.14 250);
  --color-accent-2: oklch(16% 0.015 250);
  --color-quote: oklch(45% 0.05 250);
}
html[data-theme="dark"] {
  --color-global-bg: oklch(18% 0.01 250);
  --color-global-text: oklch(89% 0.008 250);
  --color-muted: oklch(68% 0.012 250);
  --color-link: oklch(75% 0.11 235);
  --color-accent: oklch(76% 0.12 240);
  --color-accent-2: oklch(95% 0.006 250);
  --color-quote: oklch(78% 0.04 250);
}
```

=== Level 2: Jinja2 Template Overlay & 8 Plugin Slots

Any file in `themes/override/templates/` takes precedence over the active theme and `_base`. Useful filters: `| tag_slug` (`/tags/{{ t | tag_slug }}/`), `| toc_tree`, and `| url` (subpath prefixing). All 8 plugin slots: `head_end`, `body_start`, `navbar_end`, `article_header_end`, `article_footer_start`, `sidebar_right_end`, `footer_end`, `body_end`.

=== Level 3: Authoring a Child or Standalone Theme

Declare `extends = "_base"`, `styles = [...]`, and `scripts = [...]` in `themes/<my-theme>/theme.toml`, supplying only CSS/JS overrides and optional hook partials (`meta_actions.html`, `theme_chrome_top.html`, `theme_chrome_bottom.html`).

#callout(title: "Never extend base.html from a child theme", type: "warn")[
  Do not write `{% extends "base.html" %}` inside a child theme's `base.html` — Jinja2 `ChoiceLoader` would recurse infinitely. Always use declarative `theme.toml` inheritance.
]

Previous: #link("/docs/guide/03-configuration/")[← Configuration Reference] · Next: #link("/docs/customization/02-plugins-and-ecosystem/")[Plugins & Ecosystem →]
