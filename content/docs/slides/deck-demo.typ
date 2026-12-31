#import "@cianel/core:0.1.0": slide-meta

// 16:9 presentation canvas + warm-paper palette and cross-platform CJK font stack.
#set page(paper: "presentation-16-9", margin: 1.8cm, fill: rgb("#faf6ed"))
#set text(font: ("Noto Sans SC", "Microsoft YaHei", "PingFang SC", "DejaVu Sans"), lang: "en", fill: rgb("#302b26"), size: 22pt)

// Declare deck metadata; `slide_titles` labels each `#slide-N` link in the left accordion.
#slide-meta(
  title: "Slide Deck Live Demo",
  order: 1,
  date: "2026-12-24",
  event: "Cianel Docs",
  tags: ("Docs/Slides", "Typst"),
  summary: "Interactive 4-slide pure-web SVG deck demonstrating keyboard controls, left-rail outline, Touying HTML, and opt-in PDF download.",
  slide_titles: ("Pure-Web Slides", "Keyboard & Outline", "SVG & Touying Modes", "Opt-In PDF Button"),
)

// Reusable slide layout helpers: top folio rule, bold heading, and muted footer note.
#let red = rgb("#a43625")
#let folio(n, label) = [
  #text(size: 14pt, fill: red, weight: "bold")[CIANEL DOCS  /  #label #h(1fr) 0#n  /  04]
  #v(6pt)
  #line(length: 100%, stroke: 0.7pt + rgb("#b8aa99"))
  #v(1fr)
]
#let title(body) = text(size: 38pt, weight: "bold", body)
#let foot(body) = [
  #v(1fr)
  #text(size: 16pt, fill: rgb("#665a50"), body)
]

// Each `#pagebreak()` starts a new compiled `slide-N.svg` frame.
#folio(1, "PURE-WEB SLIDES")
#title[Crisp slides, zero PDFs in \_site/]
#v(18pt)
#text(size: 26pt)[
  Write `#slide-meta(...)` with `#set page(paper: "presentation-16-9")`.
  Every slide compiles to a sharp inline SVG with full CJK support.
]
#foot[English · Press → or Space to advance  |  Use the left accordion to jump between slides.]

#pagebreak()
#folio(2, "KEYBOARD & OUTLINE")
#title[Synced with the left accordion]
#v(18pt)
#text(size: 26pt)[
  - `←` / `→` / `Space` — step backward & forward
  - `Home` / `End` — jump to first or last slide
  - `F` — fullscreen  ·  `Z` — zero-shift Focus mode
  - URL hash `#slide-N` keeps deep links shareable
]
#foot[Declare `slide_titles: (...)` inside `#slide-meta` to label every outline link.]

#pagebreak()
#folio(3, "SVG & TOUYING MODES")
#title[Works standalone or with Touying]
#v(18pt)
#text(size: 26pt)[
  - *Default (zero extra deps):* Multi-page SVG viewer (`slide-1.svg` … `slide-N.svg`)
  - *Optional `touying-html`:* Sync via `[[typst.local_packages]]` + `cianel sync-packages`
  - Automatic graceful fallback to SVG if `touying-html` compilation fails
]
#foot[Web builds always emit pure HTML/SVG — never static PDF iframes.]

#pagebreak()
#folio(4, "OPT-IN PDF BUTTON")
#title[Add ↓ PDF only where you want it]
#v(18pt)
#text(size: 24pt, font: ("Maple Mono NF CN", "Cascadia Mono", "Consolas", "DejaVu Sans Mono"))[
  \#slide-meta(..., pdf: true)
]
#v(14pt)
#text(size: 22pt)[Inherit via `site.toml` (`[build].pdf`) → `_meta.toml` (`pdf = true`) → doc/slide (`pdf: true/false`).]
#foot[View the Chinese companion deck at /zh/slides/deck-demo/ .]
