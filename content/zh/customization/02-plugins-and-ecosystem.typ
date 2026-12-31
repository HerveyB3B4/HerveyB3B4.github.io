#import "@cianel/core:0.1.0": doc
#import "@cianel/compat:0.1.0": compat-frame

#show: doc.with(
  title: "插件系统、Typst 生态与架构",
  date: "2026-12-26",
  order: 2,
  tags: ("中文/插件", "Typst"),
  summary: "五层统一 Typst 包挂载台、@cianel/compat:0.1.0、15 个 Typst Universe 包实测兼容矩阵、CianelPlugin API（setup + 8 个构建钩子）与 200 页基准。",
)
#set text(lang: "zh")

_简体中文 · #link("/docs/customization/02-plugins-and-ecosystem/")[Read in English →]_

Cianel 采用精简微内核架构（`stage → scan → cache & compile → artifacts → plugins → render → post`），内置 `CianelPlugin` 协议（`setup` + 8 个构建钩子）并最大限度兼容 Typst 包生态。

== 1. 五层统一 Typst `--package-path`

由于 Typst CLI 每次只接受一个 `--package-path`，Cianel 会在 `.cianel-cache/packages/` 下增量组装五层包挂载台（Windows 使用 NTFS Junction、POSIX 使用符号链接、兜底目录拷贝，优先级由低到高）：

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
      layer(5, [项目本地 `./packages/`], [最高优先级 · 支持原生 `.wasm` 插件], rgb("#a43625")),
      layer(4, [Git 拉取 `[[typst.local_packages]]`], [通过 `cianel sync-packages` 同步], rgb("#8c5630")),
      layer(3, [插件挂载 `@cianel-plugin/*`], [由 `register_typst_packages` 返回], rgb("#5b6b5c")),
      layer(2, [内置 `@cianel/core` 与 `@cianel/compat`], [随引擎内置 v0.1.0 宏包], rgb("#2f6f62")),
      layer(1, [系统本地 Typst 包], [最低优先级 · `%APPDATA%` / `~/.local/share`], rgb("#6e6558")),
    )
  ],
  caption: [五层统一包挂载优先级（`@preview/*` 直接走 Typst 官方缓存）。],
) <fig:zh-pkg-layers>

如 @fig:zh-pkg-layers 所示，`@preview/*` 官方包无需额外配置即可直接通过 Typst 原生缓存解析。

_便携导入等价写法：_ 若希望文档脱离 Cianel 也能独立编译，统一的 Typst Universe 包 `#import "@preview/cianel:0.1.0": doc, compat-frame` 与内置的 `@cianel/core:0.1.0`、`@cianel/compat:0.1.0` 导出完全等价的宏接口。另请注意，`theme.toml` 采用浅合并：子主题一旦声明 `styles = [...]`（或 `scripts = [...]`）会直接替换父主题列表，继承 `_base` 时需显式保留 `core.css` 等基础文件。

== 2. `@cianel/compat:0.1.0` 与实测兼容矩阵

混用坐标绘图或仅限分页模式的生态包时，使用 `@cianel/compat:0.1.0` 提供的辅助接口：
- `compat-frame(width:, dark_mode:, inline_div:, caption:)[...]` —— 通过 `html.frame()` 输出高清内联 SVG（`dark_mode` 支持 `"auto"` / `"invert-hue"` / `"frame-bg"` / `"preserve"`）。
- `wrap-html(fn, dark_mode:)` —— 直接包装绘图函数（如 `cetz.canvas`）。
- `compat-inline(...)` / `wrap-inline(fn)` —— 行内矢量公式 SVG（如 `whalogen`）。
- `paged-only(rule)` —— 仅在 `pdf: true` 分页导出时启用 PDF 装饰规则（如 `codly`）。
- `if-target(html: [...], paged: [...])` —— 清晰区分网页与 PDF 双目标内容。

#table(
  columns: (auto, auto, 1fr),
  table.header([生态包], [兼容模式], [实测结果（Typst 0.15.1）]),
  [`@preview/mitex:0.2.8`], [原生 HTML / WASM], [LaTeX 直接转原生 MathML],
  [`@preview/physica:0.9.8`], [原生 HTML], [偏导、二阶导与狄拉克符号直出 MathML],
  [`@preview/tablem:0.3.0`], [原生 HTML], [Markdown 表格直出语义 `<table>`],
  [`@preview/cmarker:0.1.10`], [原生 HTML / WASM], [内嵌 Markdown 直出 HTML],
  [`@preview/pintorita:0.1.4`], [原生 HTML / WASM], [时序图经 WASM 直接生成矢量图],
  [`@preview/theorion:0.6.1`], [原生 HTML], [直接渲染提示与标注框],
  [`@preview/zebraw:0.6.3`], [原生 HTML], [需加 `#show: zebraw-init` 与 `#show: zebraw`],
  [`@preview/cetz:0.5.3`], [`compat-frame`], [2D 矢量绘图输出内联 SVG],
  [`@preview/fletcher:0.5.8`], [`compat-frame`], [状态机与流程图输出内联 SVG],
  [`@preview/lilaq:0.7.0`], [`compat-frame(dark_mode: "frame-bg")`], [科学图表带暗色衬底保护 SVG],
  [`@preview/zap:0.6.0`], [`compat-frame(dark_mode: "frame-bg")`], [电路原理图输出内联 SVG],
  [`@preview/lovelace:0.3.1`], [`compat-frame(width: 390pt)`], [伪代码保留行号与缩进网格],
  [`@preview/gentle-clues:1.3.3`], [`compat-frame(width: 410pt)`], [卡片提示框保留图标与圆角网格],
  [`@preview/whalogen:0.3.0`], [`wrap-inline`], [行内化学方程式输出 SVG],
  [`@preview/codly:2.0.0`], [`paged-only(codly)`], [`pdf: true` 时启用装饰框，网页保留原生代码与复制按钮],
)

== 3. 内置插件（执行优先级）

#table(
  columns: (auto, auto, 1fr),
  table.header([优先级], [插件], [职责]),
  [`10`], [`docs`], [`doc` 与 `page`、递归目录树、面包屑、DFS 上下页与自动着陆页],
  [`20`], [`slides`], [`slide` 类型（`touying_html` 失败自动回退 SVG）与左侧大纲],
  [`50`], [`archive`], [`/archive/` 与 `[feeds]` RSS 2.0 / Atom 1.0 / `sitemap.xml` / `robots.txt`],
  [`60`], [`tags`], [`/tags/` 与 `/tags/<slug>/`、多级标签与倒排索引相关推荐],
  [`70`], [`search`], [`/search-index.json` 与可选 Pagefind `post_build` 索引],
  [`80`], [`backlinks`], [内部 `<a href>` 与 `[[wiki]]` 反向链接解析],
  [`90`], [`comments`], [通过 `article_footer_start` 槽位注入 Giscus（默认关闭）],
)

== 4. 编写自定义插件（`setup` + 8 个构建钩子）

将 `.py` 文件放入 `plugins/`（或通过 `[project.entry-points."cianel.plugins"]` 分发），暴露 `plugin = ...` 或 `create_plugin(config)` 即可自动加载。

生命周期包含 1 个初始化方法（`setup`）+ 8 个构建钩子：`register_typst_packages`、`register_content_types`、`resolve_pipeline`、`before_build`、`transform_page`、`generate_pages`、`inject_slots`、`post_build`。

=== 示例 A：槽位注入

```python
from cianel.models import SlotInjection
from cianel.plugins.protocol import CianelPlugin

class ReadingBadgePlugin(CianelPlugin):
    name = "reading_badge"

    def inject_slots(self, ctx, page):
        mins = getattr(page, "extra", {}).get("reading_minutes")
        if not mins:
            return []
        return [SlotInjection(slot="article_header_end", html=f'<span class="tl-meta-line">约 {mins} 分钟</span>')]

plugin = ReadingBadgePlugin()
```

=== 示例 B：自定义内容类型

```python
from cianel.models import ContentTypeSpec
from cianel.plugins.protocol import CianelPlugin

class LabLogPlugin(CianelPlugin):
    name = "lab_log"

    def register_content_types(self, ctx):
        return [ContentTypeSpec(name="lab", template="doc.html", index_in_archive=True, index_in_feeds=False)]

plugin = LabLogPlugin()
```

_（无额外 Python 逻辑时，直接在 `site.toml` 添加 `[types.lab]` 即可。）_

=== 示例 C：挂载插件自带 Typst 包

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

通过 `pyproject.toml` 对外分发：

```toml
[project.entry-points."cianel.plugins"]
my_plugin = "my_pkg:create_plugin"
```

== 5. 200 页合成性能基准（`tests/bench_200_pages.py`）

在 *200 篇中英混排合成 Typst 页面*（含共享 `#import`、数学公式与代码高亮，Typst `0.15.1`，Windows，Python `3.13.9`）上实测：

#table(
  columns: (1fr, auto, auto, auto),
  table.header([场景], [总耗时], [命中 / 重编], [命中率]),
  [冷构建（`--mode bundle`）], [*`1.76s`*], [`0 / 200`], [`0.0%`],
  [冷构建（`--mode parallel`，默认）], [*`3.13s`*], [`0 / 200`], [`0.0%`],
  [热构建（0 修改，默认）], [*`0.48s`*], [`200 / 0`], [*`100.0%`*],
  [增量构建（改 1 篇，默认）], [*`0.55s`*], [`199 / 1`], [*`99.5%`*],
)

上一章：#link("/zh/customization/01-theming-and-layout/")[← 主题定制与对称布局] · 下一章：#link("/zh/customization/03-cli-and-troubleshooting/")[CLI 参考与排错 →]
