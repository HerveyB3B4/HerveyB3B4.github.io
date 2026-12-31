#import "@cianel/core:0.1.0": doc

#show: doc.with(
  title: "CLI 参考与常见问题排错",
  date: "2026-12-25",
  order: 3,
  tags: ("中文/CLI",),
  summary: "全部 7 个 Cianel CLI 子命令参数说明，以及 Typst、CJK 字体、RSS、搜索、幻灯片与 Windows 常见问题排错。",
)
#set text(lang: "zh")

_简体中文 · #link("/docs/customization/03-cli-and-troubleshooting/")[Read in English →]_

全局参数：**`--root <目录>`**（默认为 `.`）可放在任意子命令之前，例如 `uv run cianel --root ./my-site build`。

== 1. 子命令一览

=== `cianel build`
构建静态站点至 `_site/`（默认仅产出公开页面与显式开启 `pdf: true` 的下载文件）。

#table(
  columns: (auto, 1fr),
  table.header([参数], [说明]),
  [`--mode {auto,parallel,bundle}`], [覆盖 `[build].compiler_mode`],
  [`-j, --jobs N`], [覆盖并发线程数],
  [`--no-cache`], [构建前清空 `.cianel-cache`],
  [`--clean`], [构建前删除 `_site/`],
  [`--local` / `--with-drafts`], [包含仅本地目录（`[LOCAL]`）与 `draft: true` 草稿（`[DRAFT]`）],
  [`--only PATH [...]`], [仅编译指定文件或目录],
  [`--changed` / `--since REF`], [仅编译 Git 改动文件],
  [`--site-url URL`], [覆盖订阅源与永久链接使用的 `site.url`],
  [`--profile`], [打印各阶段耗时明细],
)

=== `cianel dev`
启动 `watchfiles` + SSE 实时预览服务器（含本地文档库与草稿、CSS 热替换）。参数：`--host ADDR`、`--port PORT`、`--with-search`、`--open`。

=== `cianel publish <paths...>`
编译校验目标文件，收集仓库内 Typst `--deps` 关联文件并精准提交。参数：`-m, --message MSG`、`--mark-published`、`--push`、`--dry-run`。

=== 其他命令

#table(
  columns: (auto, 1fr),
  table.header([命令], [说明]),
  [`cianel new <doc\|slide\|page> <path>`], [新建 `.typ` 脚手架（可选 `--title TITLE`）],
  [`cianel sync-packages`], [拉取或更新 `[[typst.local_packages]]`（支持 `--update`、`--dry-run`）],
  [`cianel cache <stats\|clear\|prune>`], [查看缓存占用、清空缓存或清理失效条目],
  [`cianel doctor [--json]`], [自检 Python、Typst、`uv`、Pagefind、`site_url`、`publish_mode`、`pdf_default`、订阅源、插件与包挂载台],
)

== 2. 常见问题与排错 FAQ

- *Typst HTML 导出报错：* Cianel 要求 *Typst `>= 0.15.0`* 以支持原生 MathML、`--deps-format json` 与 `bundle` 导出，请先升级 `typst`。
- *SVG 幻灯片或导出 PDF 中文缺字：* HTML 页面通过 webfont CSS 加载 `Maple Mono NF CN`，SVG 幻灯片与按需 PDF 导出默认开启系统字体。在极简 Linux CI 镜像上可安装 `fonts-noto-cjk` 或配置 `[typst].font_paths`。
- *为什么本地 `rss.xml` 显示 `https://example.com`？* 本地终端没有 `GITHUB_REPOSITORY` 与 `CNAME`；测试线上地址可传 `--site-url https://yourname.github.io`，GitHub Actions 中会自动解析真实域名。
- *未安装 Pagefind 怎么办？* `search.engine = "auto"` 会自动回退到零依赖内置 `/search-index.json`（`Ctrl/Cmd+K`）。
- *幻灯片没有走 `touying-html`：* 执行 `uv run cianel doctor` 检查 `touying_html_ready`。取消注释 `site.toml` 中的 `touying`、`touying-html` 及其必需依赖 `@local/zoetrope:0.1.0`（`https://github.com/zral0kh/zoetrope`）并运行 `uv run cianel sync-packages`；若编译失败会自动回退到 SVG 幻灯片。
- *升级 Typst 后疑似缓存过期：* 执行 `uv run cianel build --no-cache` 或 `uv run cianel cache clear`。
- *Windows 符号链接权限报错：* Cianel 会自动回退到无需管理员权限的 NTFS Junction（`mklink /J`），最终兜底为目录拷贝。
- *为什么个别脚注没有浮到右边栏？* 为保证 HTML 合法性与可读性，`<table>`/`<figcaption>` 内或包含列表/代码块/引用等块级元素的脚注会安全留在文末 `<section role="doc-endnotes">`。

上一章：#link("/zh/customization/02-plugins-and-ecosystem/")[← 插件系统与 Typst 包生态] · 下一章：#link("/zh/slides/deck-demo/")[中文幻灯片演示 →]
