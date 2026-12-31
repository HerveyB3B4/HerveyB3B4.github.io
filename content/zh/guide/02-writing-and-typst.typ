#import "@cianel/core:0.1.0": doc, callout, proof, marginnote, hr

#show: doc.with(
  title: "写作指南与元素实测",
  date: "2026-12-29",
  order: 2,
  tags: ("中文/指南", "Typst"),
  summary: "doc/page/_meta.toml 完整参数表，以及原生 MathML、overline、Tufted 宽屏边注、图表注、Callout、推导与选择性发布实测。",
)
#set text(lang: "zh")

_简体中文 · #link("/docs/guide/02-writing-and-typst/")[Read in English →]_

Cianel 中的所有文章均为 `content/` 目录下的标准 *Typst 0.15+* 源码。网页端默认输出轻量 *HTML + MathML + SVG*；任意单篇、目录或整站均可通过三级继承（`site.toml` → `_meta.toml` → 单篇 `pdf: true`）按需开启带增量缓存的 **`↓ PDF`** 下载按钮。

== 1. 统一 `doc` 类型

随笔、教程、课程记录与论文精读笔记统一使用 `doc` 类型（`post`、`note`、`paper` 为其别名）。#footnote[单次编译直出元数据机制会在 HTML 中写入 `<meta name="cianel-meta" ...>`，完全省去额外的 `typst query` 进程。] 只有填写 `authors`、`venue`、`arxiv`、`tldr` 等字段时才会显示学术引文行，普通文章保持清爽。

```typst
#import "@cianel/core:0.1.0": doc

#show: doc.with(
  title: "Attention Is All You Need 精读",
  date: "2026-12-28",
  tags: ("Papers/NLP", "Math"),
  summary: "为什么缩放点积可以稳定 softmax 梯度？",
)
```

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([参数], [默认值], [说明]),
    [`title`], [`""`], [文档标题（`<h1>`、列表、搜索与 RSS）],
    [`date`], [`none`], [`"YYYY-MM-DD"` 发布日期（归档排序与 RSS `pubDate`）],
    [`updated`], [`none`], [可选最后更新日期（显示在版权声明中）],
    [`tags`], [`()`], [标签元组；支持 `/` 多级标签（如 `"Sys/OS"`）],
    [`summary`], [`none`], [列表、搜索与 RSS/Atom 摘要],
    [`type`], [`"doc"`], [`"doc"`、`"page"`、`"slide"` 或自定义 `[types.*]`],
    [`layout`], [`none`], [指定 Jinja2 模板名（如 `"blank"`、`"raw"`）],
    [`order`], [`none`], [目录树与着陆页中的数字排序权重],
    [`chapter`], [`none`], [可选章节元信息（写入 `page.meta`）],
    [`publish`], [`none`], [显式覆盖 `[publish].default_publish` 策略],
    [`draft`], [`false`], [`true` 时在生产构建中隐藏（`cianel dev` / `--local` 中可见）],
    [`unlisted`], [`false`], [`true` 时仍生成 URL，但从归档/标签/搜索/反链/RSS 中隐藏],
    [`pdf`], [`none`], [`true` / `false` 覆盖 `_meta.toml` / `[build].pdf`，控制是否生成 `↓ PDF` 下载按钮],
    [`show_children`], [`none`], [在目录 `index.typ` 中设 `false` 可关闭自动子结构列表],
    [`prose_font`], [`none`], [单页覆盖字体族：`"mono"` / `"sans"` / `"serif"`],
    [`width`], [`none`], [可选宽度元数据（写入 `page.meta`）],
    [`toc`], [`true`], [设为 `false` 隐藏本页标题大纲],
    [`sidebar`], [`true`], [设为 `false` 隐藏左侧手风琴导航栏],
    [`comments`], [`none`], [设为 `false` 关闭本页 Giscus 评论],
    [`slug`], [`none`], [覆盖 URL 末尾文件名段],
    [`route`], [`none`], [直接指定完整路由（如 `"/custom/url/"`）],
    [`authors`, `venue`, `year`, `arxiv`, `pdf_url`, `code_url`, `doi`, `tldr`], [`()` / `none`], [可选论文引文字段（仅填写时渲染顶部引文行）],
    [`status`, `event`], [`none`], [可选阅读状态或活动信息],
    [`license`], [`none`], [`false` 隐藏版权框；字符串或字典可单页覆盖],
    [`custom_css`, `custom_js`], [`()`], [单页额外注入的 CSS / deferred JS URL],
    [`extra`], [`(:)`], [任意自定义字典，保留在 `page.meta.extra`],
  ),
  caption: [`@cianel/core:0.1.0` 中 `doc.with(...)` 的完整参数契约。],
) <tbl:zh-doc-params>

请看 @tbl:zh-doc-params —— 在 `qianmo` 主题中悬停该交叉引用即可弹出 ScholarPhi 风格预览浮窗，无需离开当前阅读位置。

== 2. 独立自定义 `page`

`page` 适用于 `/about/`、友链、简历或导航页，使用 `blank.html` 渲染（无左侧栏、无大纲），默认不混入 `/archive/`、`/tags/` 与 RSS：

```typst
#import "@cianel/core:0.1.0": page
#show: page.with(title: "友链", date: "2026-12-31", license: false)
```

== 3. 多层目录与 `_meta.toml`

`content/` 下支持任意深度嵌套。在目录中放置 `_meta.toml` 即可控制标题、排序、树根边界与折叠行为：

#table(
  columns: (auto, auto, auto, 1fr),
  table.header([键名], [类型], [默认值], [说明]),
  [`title`], [string], [目录名], [面包屑、侧栏手风琴与着陆页显示标题],
  [`description`], [string], [`""`], [目录着陆页副标题],
  [`order`], [int], [`none`], [同级目录排序权重],
  [`auto_tree`], [bool], [继承插件默认], [是否显示左侧导航手风琴],
  [`tree_root`], [bool], [`false`], [以此目录作为独立侧栏树根（如 `/docs/` 与 `/zh/`）],
  [`collapsed`], [bool], [`false`], [非当前分支时默认折叠],
  [`generate_index`], [bool], [`true`], [缺少 `index.typ` 时是否自动生成 `folder.html`],
  [`publish`], [bool], [继承上级], [设为 `false` 标记为仅本地目录（可被子目录或单篇覆盖）],
  [`pdf`], [bool], [继承上级], [设为 `true` 为该目录下所有文档启用 `↓ PDF` 下载按钮],
)

存在 `index.typ` 时会在正文下方自动附带递归子结构（传 `show_children: false` 可关闭）；跨子目录 DFS *上一页 / 下一页* 链接自动生成。

== 4. 原生 MathML 与 `overline` 上划线

行内公式（$alpha + beta = gamma$）与块级公式直接导出为浏览器原生 MathML，无需 KaTeX/MathJax JS。由于 Typst 0.15 默认在 MathML 导出中忽略 `math.overline`，`@cianel/core:0.1.0` 已自动将其改写为支持拉伸的 CSS 上划线：

$ overline(A + B) = overline(A) dot overline(B), quad f(x) = cases(1 & "若" x = 0, (sin x) / x & "其他") $

矩阵与行列式同样原生直出：

$ bold(A) = mat(1, 2; 3, 4), quad det(bold(A)) = 1 dot 4 - 2 dot 3 = -2 $

== 5. Tufted 宽屏边注、图注与表注

宽屏（`>= 1140px`）下，脚注、`#marginnote` 以及表注/图注均自动浮动到对称右侧边栏，绝不偏移中间正文列。#footnote[
  多段落脚注同样会精确对齐引用角标。

  在移动端或窄屏（`< 1140px`）下，脚注会自动折叠为角标后的圆角胶囊，点击即可在行内展开。
] 你也可以用 `#marginnote[...]`#marginnote[无编号右栏边注 —— 移动端显示为行内虚线批注，导出 PDF 时自动转为普通脚注。] 添加无编号批注。

*安全兜底规则：* 放在 `<table>` 或 `<figcaption>` 内部的脚注，或包含列表、代码块、引用、表格等块级元素的脚注，会安全保留在文末 `<section role="doc-endnotes">` 中。在 `site.toml` 的 `[theme]` 下设置 `margin_notes = false` 可全局恢复传统文末脚注。

== 6. Callout、折叠推导与分割线

#callout(title: "提示", type: "note")[默认克制主色左边框（`type: "note"`）。]
#callout(title: "技巧", type: "tip")[暖灰辅助左边框（`type: "tip"`）。]
#callout(title: "警告", type: "warn")[朱砂链接色左边框（`type: "warn"`）。]

#proof(title: "展开推导（网页端原生 <details> 折叠）")[
  网页端渲染为可键盘操作的折叠 `<details>` 块；开启 `pdf: true` 导出 PDF 时自动展开为线框区块。
]

下方分割线由 `#line(length: 100%)`（或 `#hr()`）直接转换而来，而 `#compat-frame` 内部的 `#line` 会保留原生矢量线条：

#line(length: 100%)

== 7. 参考文献与反向链接

标准 Typst `#bibliography("refs.bib", title: "参考文献")` 与 `@citekey` 引用直接可用。任意内部链接（例如前往 #link("/zh/slides/paper-note-demo/")[论文精读笔记演示]）都会通过 `[plugins.backlinks]` 自动在目标页底部生成 *Linked from* 反向链接。

== 8. 本地文档库拆分与按需 PDF 下载

同一个仓库即可同时充当 **本地文档库**、**个人博客** 与 **指南网站**，仅靠两套对称的三级继承开关：

- *可见性（`publish`）：* `site.toml`（`default_publish`、`local_only`）→ 最近 `_meta.toml`（`publish = true/false`）→ 单篇（`publish: true/false`、`draft: true`）。
  - 生产构建 `cianel build` 仅输出公开页面至 `_site/`。
  - 本地预览 `cianel dev`（或 `cianel build --local`）完整构建并检索本地文档库，未公开条目显示 `[LOCAL]` / `[DRAFT]` 标记。
  - 若不想把私密 `.typ` 源文件推送到公开 GitHub 仓库，只需在 `.gitignore` 中取消注释 `content/local/`（本地仍可实时预览与搜索）。
  - 底层扫描忽略（如 `**/assets/**`）仍放在 `.cianelignore` / `[publish].exclude`。
- *PDF 下载（`pdf`）：* `site.toml`（`[build].pdf = false`）→ 最近 `_meta.toml`（`pdf = true/false`）→ 单篇（`pdf: true/false`）。改为 `pdf: false` 后会自动移除按钮并清理旧 `.pdf` 文件。
- *隐藏列表页：* 设置 `unlisted: true` 仍会生成直达 URL，但从归档、标签、搜索、反链和 RSS 中排除。
- *沿 `--deps` 精准提交：* `cianel publish` 先编译校验，再收集相关图片/辅助文件并精准提交：

```bash
uv run cianel publish content/writing/my-note.typ --mark-published --dry-run
uv run cianel publish content/writing/my-note.typ --mark-published -m "publish: my-note" --push
```

上一章：#link("/zh/guide/01-getting-started/")[← 快速开始与部署] · 下一章：#link("/zh/guide/03-configuration/")[全量配置参考 →]
