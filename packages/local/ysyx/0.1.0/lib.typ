// @local/ysyx:0.1.0 — Dual-target HTML/PDF helpers for OneStudentOneChip (YSYX) notes.

#import "@cianel/core:0.1.0": callout
#import "@cianel/compat:0.1.0": compat-frame, in-frame
#import "@preview/theorion:0.6.0" as theorion
#import "@preview/fletcher:0.5.8" as fletcher

#let _cjk-diagram-fonts = ("Noto Sans SC", "Noto Sans CJK SC", "Microsoft YaHei", "SimSun")
#let _isa-fonts = ("Maple Mono NF CN", "Consolas", "Noto Sans SC", "Noto Sans CJK SC", "Microsoft YaHei")

/// Exercise / question block: clean qianmo callout in HTML, Theorion note-block in PDF.
#let question(body) = context {
  if target() == "html" {
    callout(title: "练习 / 思考", type: "note", body)
  } else {
    theorion.note-block(
      fill: rgb("#118D8D"),
      title: theorion.theorion-i18n-map.at("exercise"),
      icon-name: "pencil",
      body,
    )
  }
}

/// Discussion / problem block: clean qianmo tip callout in HTML, Theorion note-block in PDF.
#let discussion(body) = context {
  if target() == "html" {
    callout(title: "延伸讨论", type: "tip", body)
  } else {
    theorion.note-block(
      fill: rgb("#118D8D"),
      title: theorion.theorion-i18n-map.at("problem"),
      icon-name: "question",
      body,
    )
  }
}

/// Tip / reading-hint block.
#let tip-block(body) = context {
  if target() == "html" {
    callout(title: "阅读提示", type: "tip", body)
  } else {
    theorion.tip-block(body)
  }
}

/// Spec excerpt / quote block.
#let quote-block(body) = context {
  if target() == "html" {
    callout(title: none, type: "note", body)
  } else {
    theorion.quote-block(body)
  }
}

/// Common document setup for migrated YSYX notes.
/// Unwraps HTML-ignored #align(...) outside SVG frames while preserving PDF & SVG alignment.
#let ysyx-setup(body) = {
  set text(lang: "zh")
  show align: it => context {
    if target() == "html" and not in-frame.get() {
      it.body
    } else {
      it
    }
  }
  context if target() == "paged" {
    set text(font: ("Noto Serif SC", "Noto Serif CJK SC", "SimSun", "Microsoft YaHei"))
    show raw: set text(
      size: 8.5pt,
      font: ("Maple Mono NF CN", "Consolas", "Noto Sans SC", "Microsoft YaHei"),
    )
    body
  } else {
    body
  }
}

/// Fletcher FSM diagram rendered as crisp inline SVG in HTML (light/dark safe) and vector in PDF.
#let fsm-diagram(..args) = compat-frame(dark_mode: "frame-bg")[
  #set text(size: 8.5pt, lang: "zh", font: _cjk-diagram-fonts)
  #fletcher.diagram(..args)
]

// --- Dual-target RISC-V instruction-format bitfield tables (lifted from F6_v2407) ---

#let _isa-frame(body) = context {
  if target() == "html" {
    html.elem(
      "div",
      attrs: (class: "cianel-frame cianel-frame-inline", "data-cianel-frame": "frame-bg"),
      html.elem(
        "div",
        attrs: (class: "cianel-frame-body"),
        html.frame(box(width: 450pt, {
          in-frame.update(true)
          set text(size: 8.5pt, lang: "zh", font: _isa-fonts, fill: rgb("#1e1b18"))
          set raw(lang: none)
          body
          in-frame.update(false)
        })),
      ),
    )
  } else {
    body
  }
}

#let bit-range(hi, lo) = table.cell(
  stroke: none,
  inset: (x: 3pt, bottom: 3pt),
)[
  #text(size: 8pt)[#hi]
  #h(1fr)
  #text(size: 8pt)[#lo]
]

#let field(content, color) = table.cell(
  fill: color,
  stroke: 0.7pt + black,
  inset: (x: 3pt, y: 7pt),
)[#content]

#let field-note(bits, description) = table.cell(
  stroke: none,
  inset: (x: 1pt, top: 3pt),
)[
  #text(size: 8pt)[#bits]
  #linebreak()
  #text(size: 8pt)[#description]
]

#let r-type-table(funct7, funct3, opcode, instr) = _isa-frame(
  table(
    columns: (7fr, 5fr, 5fr, 3fr, 5fr, 7fr),
    align: center,
    inset: 0pt,
    stroke: none,
    bit-range(31, 25), bit-range(24, 20), bit-range(19, 15), bit-range(14, 12), bit-range(11, 7), bit-range(6, 0),
    field([`funct7`], rgb("#E9E9E9")),
    field([`rs2`], rgb("#DFF8F4")),
    field([`rs1`], rgb("#DFF8F4")),
    field([`funct3`], rgb("#F7E8F7")),
    field([`rd`], rgb("#FCE4E4")),
    field([`opcode`], rgb("#E9E9E9")),
    field-note(7, [#raw(funct7)]),
    field-note(5, [src2]),
    field-note(5, [src1]),
    field-note(3, [#raw(funct3)]),
    field-note(5, [dest]),
    field-note(7, [#raw(opcode)#linebreak()#instr]),
  ),
)

#let i-type-table(opcode, funct3, instr, imm-desc) = _isa-frame(
  table(
    columns: (12fr, 5fr, 3fr, 5fr, 7fr),
    align: center,
    inset: 0pt,
    stroke: none,
    bit-range(31, 20), bit-range(19, 15), bit-range(14, 12), bit-range(11, 7), bit-range(6, 0),
    field([`imm[11:0]`], rgb("#F3F8DD")),
    field([`rs1`], rgb("#DFF8F4")),
    field([`funct3`], rgb("#F7E8F7")),
    field([`rd`], rgb("#FCE4E4")),
    field([`opcode`], rgb("#E9E9E9")),
    field-note(12, imm-desc),
    field-note(5, [base]),
    field-note(3, [#raw(funct3)]),
    field-note(5, [dest]),
    field-note(7, [#raw(opcode)#linebreak()#instr]),
  ),
)

#let s-type-table(opcode, funct3, instr) = _isa-frame(
  table(
    columns: (7fr, 5fr, 5fr, 3fr, 5fr, 7fr),
    align: center,
    inset: 0pt,
    stroke: none,
    bit-range(31, 25), bit-range(24, 20), bit-range(19, 15), bit-range(14, 12), bit-range(11, 7), bit-range(6, 0),
    field([`imm[11:5]`], rgb("#F3F8DD")),
    field([`rs2`], rgb("#DFF8F4")),
    field([`rs1`], rgb("#DFF8F4")),
    field([`funct3`], rgb("#F7E8F7")),
    field([`imm[4:0]`], rgb("#F3F8DD")),
    field([`opcode`], rgb("#E9E9E9")),
    field-note(7, [`offset[11:5]`]),
    field-note(5, [src]),
    field-note(5, [base]),
    field-note(3, [#raw(funct3)]),
    field-note(5, [`offset[4:0]`]),
    field-note(7, [#raw(opcode)#linebreak()#instr]),
  ),
)

#let u-type-table(opcode, instr) = _isa-frame(
  table(
    columns: (20fr, 5fr, 7fr),
    align: center,
    inset: 0pt,
    stroke: none,
    bit-range(31, 12), bit-range(11, 7), bit-range(6, 0),
    field([`imm[31:12]`], rgb("#F3F8DD")),
    field([`rd`], rgb("#FCE4E4")),
    field([`opcode`], rgb("#E9E9E9")),
    field-note(20, [`U-immediate[31:12]`]),
    field-note(5, [dest]),
    field-note(7, [#raw(opcode)#linebreak()#instr]),
  ),
)
