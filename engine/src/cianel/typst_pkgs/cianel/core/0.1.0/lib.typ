// @cianel/core:0.1.0 — Core metadata & semantic writing macros for cianel.
// Compatible with Typst 0.15 HTML export, Bundle export, and PDF (paged) export.

// Typst 0.14 omits the HTML APIs when compiling without the HTML feature.
#let _is-html() = {
  let t = dictionary(std).at("target", default: none)
  t != none and t() == "html"
}
#let _html-mod() = dictionary(std).at("html", default: none)

#let _in-frame = state("cianel-in-frame", false)

#let _emit-meta(meta) = context {
  if _is-html() {
    _html-mod().elem("meta", attrs: (name: "cianel-meta", content: json.encode(meta)))
  } else {
    [#metadata(meta) <cianel-meta>]
  }
}

/// Unified base document template for essays, tutorials, courses, and paper notes.
#let doc(
  title: "",
  date: none,
  updated: none,
  tags: (),
  summary: none,
  type: "doc",
  layout: none,
  order: none,
  chapter: none,
  publish: none,
  draft: false,
  unlisted: false,
  pdf: none,         // Optional override for web ↓ PDF download button (true | false | none=inherit)
  show_children: none,
  prose_font: none,
  width: none,
  toc: true,
  sidebar: true,
  comments: none,
  slug: none,
  route: none,
  authors: (),
  venue: none,
  year: none,
  arxiv: none,
  pdf_url: none,
  code_url: none,
  doi: none,
  tldr: none,
  status: none,
  event: none,
  license: none,
  custom_css: (),
  custom_js: (),
  extra: (:),
  body,
) = {
  let meta = (
    title: title,
    date: date,
    updated: updated,
    tags: tags,
    summary: summary,
    type: type,
    layout: layout,
    order: order,
    chapter: chapter,
    publish: publish,
    draft: draft,
    unlisted: unlisted,
    pdf: pdf,
    show_children: show_children,
    prose_font: prose_font,
    width: width,
    toc: toc,
    sidebar: sidebar,
    comments: comments,
    slug: slug,
    route: route,
    authors: authors,
    venue: venue,
    year: year,
    arxiv: arxiv,
    pdf_url: pdf_url,
    code_url: code_url,
    doi: doi,
    tldr: tldr,
    status: status,
    event: event,
    license: license,
    custom_css: custom_css,
    custom_js: custom_js,
    extra: extra,
  )

  show line: it => context {
    if _is-html() and not _in-frame.get() {
      _html-mod().elem("hr")
    } else {
      it
    }
  }

  // Typst 0.15 ignores math.overline during MathML export; emit a CSS-styled <mrow> overbar.
  show math.overline: it => context {
    if _is-html() and not _in-frame.get() {
      _html-mod().elem("mrow", attrs: (class: "cianel-overline"), it.body)
    } else {
      it
    }
  }

  // IMPORTANT: Never call `set document(...)` or `set page(...)` under HTML/bundle target,
  // because Typst 0.15 forbids `set document` inside `#document(...)` bundle members and warns on `set page`.
  // Wrapping `body` inside the paged branch prevents Typst from emitting a spurious page break after the title.
  context if not _is-html() {
    let author-list = if std.type(authors) == str { (authors,) } else { authors }
    set page(margin: (x: 2.2cm, y: 2.2cm))
    set text(size: 10.5pt)
    set heading(numbering: "1.1")
    [#metadata(meta) <cianel-meta>]
    block(below: 1.2em)[
      #text(size: 18pt, weight: "bold")[#title]
      #if date != none or author-list.len() > 0 {
        linebreak()
        text(size: 9.5pt, fill: luma(95))[
          #if author-list.len() > 0 [#author-list.join(", ") · ]
          #if venue != none [#venue · ]
          #if date != none [#date]
        ]
      }
    ]
    line(length: 100%, stroke: 0.5pt + luma(180))
    v(0.8em)
    body
  } else {
    _html-mod().elem("meta", attrs: (name: "cianel-meta", content: json.encode(meta)))
    body
  }
}

/// Horizontal divider that renders as <hr> in HTML and a subtle rule in PDF.
#let hr() = context {
  if _is-html() {
    _html-mod().elem("hr")
  } else {
    line(length: 100%, stroke: 0.5pt + luma(180))
  }
}

/// Unnumbered right-margin note in wide HTML layouts; inline note on mobile; footnote in PDF.
#let marginnote(body) = context {
  if _is-html() {
    _html-mod().elem("span", attrs: (class: "tl-marginnote", role: "note"), body)
  } else {
    footnote(body)
  }
}

// Convenient aliases mapping directly to the unified `doc` type.
#let post = doc
#let note = doc
#let paper = doc
#let page = doc.with(type: "page", layout: "blank", toc: false, sidebar: false)

/// Metadata helper for Touying slides (emits HTML <meta> or paged <cianel-meta>).
#let slide-meta(
  title: "",
  date: none,
  updated: none,
  tags: (),
  summary: none,
  order: none,
  chapter: none,
  event: none,
  slide_titles: (),
  publish: none,
  draft: false,
  unlisted: false,
  pdf: none,         // Optional override for web ↓ PDF download button (true | false | none=inherit)
  slide_mode: none,
  emit_cover: none,
  license: none,
  slug: none,
  route: none,
  extra: (:),
) = {
  let meta = (
    title: title,
    date: date,
    updated: updated,
    tags: tags,
    summary: summary,
    type: "slide",
    layout: "slide",
    order: order,
    chapter: chapter,
    event: event,
    slide_titles: slide_titles,
    publish: publish,
    draft: draft,
    unlisted: unlisted,
    pdf: pdf,
    slide_mode: slide_mode,
    emit_cover: emit_cover,
    license: license,
    slug: slug,
    route: route,
    extra: extra,
  )
  _emit-meta(meta)
}

/// Restrained callout block (semantic <aside> in HTML, subtle left-rule block in PDF).
#let callout(title: none, type: "note", body) = context {
  if _is-html() {
    _html-mod().elem(
      "aside",
      attrs: (class: "tl-callout", "data-kind": type),
      {
        if title != none {
          _html-mod().elem("div", attrs: (class: "tl-callout-title"), title)
        }
        _html-mod().elem("div", attrs: (class: "tl-callout-body"), body)
      },
    )
  } else {
    block(
      width: 100%,
      inset: (left: 10pt, right: 8pt, top: 7pt, bottom: 7pt),
      stroke: (left: 2pt + luma(120)),
      fill: luma(246),
      breakable: true,
    )[
      #if title != none [*#title* \ ]
      #body
    ]
  }
}

/// Collapsible derivation/note block (<details> in HTML, bordered block in PDF).
#let proof(title: "Show derivation", body) = context {
  if _is-html() {
    _html-mod().elem(
      "details",
      attrs: (class: "tl-details"),
      {
        _html-mod().elem("summary", title)
        _html-mod().elem("div", attrs: (class: "tl-details-body"), body)
      },
    )
  } else {
    block(
      width: 100%,
      inset: 8pt,
      stroke: 0.5pt + luma(180),
      breakable: true,
    )[
      *#title*
      #v(0.3em)
      #body
    ]
  }
}
