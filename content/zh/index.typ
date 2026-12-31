#import "@cianel/core:0.1.0": doc, callout

#show: doc.with(
  title: "Cianel 中文文档",
  date: "2026-12-31",
  tags: ("中文/总览",),
  summary: "Cianel（浅墨）v0.1.0 官方中文文档总览与阅读路径。",
)
#set text(lang: "zh")

_简体中文 · #link("/docs/")[Read in English →]_

欢迎阅读 *Cianel（浅墨）`v0.1.0`* 官方中文文档 —— 一套基于 *Typst 0.15+* 与轻量 Python（`uv`）微内核的统一引擎，同时充当你的 *本地文档库*、*个人博客* 与 *指南网站*。

所有页面默认输出轻量 *HTML + MathML + SVG*；需要为讲义、论文笔记或幻灯片提供下载时，只需在 `site.toml` / `_meta.toml` / 单篇文档开启 `pdf: true` 即可自动生成带缓存的 `↓ PDF` 下载按钮（见 #link("/zh/slides/paper-note-demo/")[论文精读笔记演示]）。

#callout(title: "双用途仓库说明", type: "tip")[
  本站点直接由 `cianel-template` 构建而成。点击 GitHub 上的 *Use this template* 即可创建你的个人站点仓库，清空 `content/docs/` 与 `content/zh/` 后即可开始写作。
]

== 阅读路径导航

#table(
  columns: (auto, 1fr),
  table.header([章节], [你将学到]),
  [#link("/zh/guide/01-getting-started/")[快速开始与部署]],
  [环境准备、双仓库解耦架构、本地实时预览、GitHub Pages 自动部署、`CNAME` 域名识别与零冲突升级。],
  [#link("/zh/guide/02-writing-and-typst/")[写作指南与元素实测]],
  [`doc.with(...)` 全参数表、独立 `page`、`_meta.toml`、原生 MathML 与 `overline`、Tufted 宽屏边注与图表注、Callout/推导与选择性发布。],
  [#link("/zh/guide/03-configuration/")[`site.toml` 全量配置参考]],
  [每一项有效配置键说明（含 `logo`/`handle`、自动 RSS/Atom/Sitemap 域名优先级、配置文件字体、行内换肤与 Giscus 评论）。],
  [#link("/zh/customization/01-theming-and-layout/")[主题定制与对称响应布局]],
  [超宽屏三栏居中布局、多级手风琴侧栏、`qianmo`/`cactus` 继承机制、3D 几何图标、3 套 OKLCH 预设、模板覆写与 8 槽位。],
  [#link("/zh/customization/02-plugins-and-ecosystem/")[插件系统与 Typst 包生态]],
  [五层统一 `--package-path`、`@cianel/compat:0.1.0`、15 个 Typst Universe 包实测矩阵、8 钩子插件 API 与 200 页性能基准。],
  [#link("/zh/customization/03-cli-and-troubleshooting/")[CLI 参考与常见问题排错]],
  [全部 7 个子命令参数表（`build`、`dev`、`publish`、`new`、`sync-packages`、`cache`、`doctor`）、本地预览拆分与常见问题处理。],
  [#link("/zh/slides/deck-demo/")[中文幻灯片实操演示]],
  [4 页纯网页 SVG 幻灯片，支持左侧大纲联动、键盘/全屏与 Touying 模式切换。],
  [#link("/zh/slides/paper-note-demo/")[论文精读笔记演示]],
  [顶部学术引文栏、按需开启的 `↓ PDF` 下载按钮、MathML、宽屏边注、折叠推导与反向链接实测效果。],
)

== 核心设计理念

- *原生 Typst，零 Node.js/WASM 依赖：* 仅需 `uv`、`jinja2`、`watchfiles` 与原生 `typst >= 0.15.0`，完整兼容 `@preview/*` 包与 `.wasm` 插件。
- *一仓多用（本地文档库 + 公开博客/指南站）：* 私有笔记放入 `local_only` 或在 `_meta.toml` 设置 `publish = false`，`cianel dev` / `cianel build --local` 中完整可见并带 `[LOCAL]` 标记，生产构建自动排除。
- *按需提供 `↓ PDF` 下载按钮：* 默认关闭（`[build].pdf = false`）；支持在 `site.toml` → `_meta.toml` → 单篇 `pdf: true/false` 三级继承覆写，启用后自动走增量缓存并挂接下载链接。
- *双索引 + 即时搜索：* 只保留 #link("/archive/")[时间归档] 与 #link("/tags/")[层级标签]，搭配 `Ctrl/Cmd+K` 全局搜索（检测到 Pagefind 自动启用，否则回退内置 `/search-index.json`）。
- *字体仅由配置控制 + 零偏移布局：* `1140px` 至 `2560px+` 超宽屏下，页眉、正文与页脚严格锁定同一中心轴，加注或开启专注模式（`Z`）绝不引起正文左右偏移。
