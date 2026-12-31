#import "@cianel/core:0.1.0": slide-meta

// 16:9 演示画布：暖宣纸底色与跨平台中文字体回退栈。
#set page(paper: "presentation-16-9", margin: 1.8cm, fill: rgb("#faf6ed"))
#set text(font: ("Noto Sans SC", "Microsoft YaHei", "PingFang SC", "DejaVu Sans"), lang: "zh", fill: rgb("#302b26"), size: 22pt)

// 声明幻灯片元数据；`slide_titles` 用于自定义左侧手风琴大纲 `#slide-N` 的标题。
#slide-meta(
  title: "中文幻灯片实操演示",
  order: 1,
  date: "2026-12-24",
  event: "Cianel 中文文档",
  tags: ("中文/幻灯片", "Typst"),
  summary: "4 页纯网页 SVG 幻灯片演示：键盘翻页、左侧大纲联动、Touying 模式与按需开启 PDF 下载按钮。",
  slide_titles: ("纯网页幻灯片", "键盘与左侧大纲", "SVG 与 Touying 模式", "按需开启 PDF 按钮"),
)

// 复用版式辅助函数：顶部页眉线（folio）、主标题（title）与底部提示（foot）。
#let red = rgb("#a43625")
#let folio(n, label) = [
  #text(size: 14pt, fill: red, weight: "bold")[CIANEL 中文文档  /  #label #h(1fr) 0#n  /  04]
  #v(6pt)
  #line(length: 100%, stroke: 0.7pt + rgb("#b8aa99"))
  #v(1fr)
]
#let title(body) = text(size: 38pt, weight: "bold", body)
#let foot(body) = [
  #v(1fr)
  #text(size: 16pt, fill: rgb("#665a50"), body)
]

// 每次 `#pagebreak()` 会生成一页独立的 `slide-N.svg` 矢量图。
#folio(1, "纯网页幻灯片")
#title[高清矢量翻页，\_site/ 零 PDF]
#v(18pt)
#text(size: 26pt)[
  使用 `#slide-meta(...)` 与 `#set page(paper: "presentation-16-9")`，
  每一页自动编译为清晰内联 SVG，并完整支持中文字体。
]
#foot[简体中文 · 按 → 或空格键翻页  |  也可直接点击左侧手风琴大纲跳转。]

#pagebreak()
#folio(2, "键盘与左侧大纲")
#title[与左侧导航栏实时同步]
#v(18pt)
#text(size: 26pt)[
  - `←` / `→` / `Space` —— 上一页 / 下一页
  - `Home` / `End` —— 快速跳转至首页 / 尾页
  - `F` —— 全屏放映  ·  `Z` —— 零偏移专注模式
  - 地址栏 `#slide-N` 哈希同步，支持直链分享
]
#foot[在 `#slide-meta` 中传入 `slide_titles: (...)` 即可自定义每页大纲标题。]

#pagebreak()
#folio(3, "SVG 与 TOUYING 模式")
#title[开箱即用，也兼容 Touying 生态]
#v(18pt)
#text(size: 26pt)[
  - *默认模式（零额外依赖）：* 多页 SVG 播放器（`slide-1.svg` … `slide-N.svg`）
  - *可选 `touying-html`：* 配置 `[[typst.local_packages]]` 后运行 `cianel sync-packages`
  - 若 `touying-html` 编译失败，自动无感回退到 SVG 模式
]
#foot[网页构建永远只产出纯 HTML/SVG，绝不嵌入静态 PDF iframe。]

#pagebreak()
#folio(4, "按需开启 PDF 按钮")
#title[只为需要的文章提供 ↓ PDF 下载]
#v(18pt)
#text(size: 24pt, font: ("Maple Mono NF CN", "Cascadia Mono", "Consolas", "DejaVu Sans Mono"))[
  \#slide-meta(..., pdf: true)
]
#v(14pt)
#text(size: 22pt)[支持三级继承：`site.toml`（`[build].pdf`）→ `_meta.toml`（`pdf = true`）→ 单篇（`pdf: true/false`）。]
#foot[英文配套演示位于 /docs/slides/deck-demo/ 。]
