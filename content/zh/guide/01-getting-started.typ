#import "@cianel/core:0.1.0": doc, callout
#import "@cianel/compat:0.1.0": compat-frame

#show: doc.with(
  title: "快速开始与部署",
  date: "2026-12-30",
  order: 1,
  tags: ("中文/指南",),
  summary: "环境准备、双仓库解耦结构、5 分钟建站、GitHub Pages 自动部署与零冲突升级。",
)
#set text(lang: "zh")

_简体中文 · #link("/docs/guide/01-getting-started/")[Read in English →]_

本章带你从零搭建并上线一个基于 *Cianel（浅墨）* 与 *Typst 0.15+* 的 GitHub Pages 站点。

== 1. 环境准备

#table(
  columns: (auto, auto, 1fr),
  table.header([工具], [版本要求], [用途]),
  [*Python*], [`>= 3.11`], [运行轻量 `cianel` 微内核（仅依赖 `jinja2` 与 `watchfiles`）],
  [*`uv`*], [最新版], [极速 Python 依赖管理与命令运行器],
  [*`typst`*], [`>= 0.15.0`], [原生 HTML/MathML、`--deps`、SVG 幻灯片与按需 PDF 下载编译],
)

*Windows (PowerShell)：*
```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
winget install --id Typst.Typst
```

*macOS (Homebrew)：*
```bash
brew install uv typst
```

*Linux：*
```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
# 从 GitHub Releases 或包管理器安装 Typst >= 0.15
```

验证安装版本：

```bash
typst --version   # 需为 typst 0.15.x 或更高
uv --version
```

== 2. 双仓库解耦架构

Cianel 将引擎/默认主题与你的个人内容完全分离，确保后续升级引擎绝不与 `content/` 产生合并冲突：

#figure(
  compat-frame(dark_mode: "frame-bg", inline_div: true)[
    #set text(font: ("Noto Sans SC", "Microsoft YaHei", "DejaVu Sans"), size: 8.5pt, fill: rgb("#302b26"))
    #let card(w, title, sub, fillc, strokec) = rect(
      width: w,
      height: 1.55cm,
      radius: 4pt,
      fill: fillc,
      stroke: 0.9pt + strokec,
      inset: (x: 8pt, y: 6pt),
    )[
      #align(center + horizon)[
        #text(weight: "bold", fill: rgb("#26221e"))[#title]
        #linebreak()
        #text(size: 7pt, fill: rgb("#5c534a"))[#sub]
      ]
    ]
    #box(width: 17.6cm, height: 2.3cm)[
      #align(center + horizon)[
        #stack(
          dir: ltr,
          spacing: 8pt,
          card(3.7cm, [cianel], [引擎 + 主题 + \@cianel/\*], rgb("#faf5eb"), rgb("#a43625")),
          align(horizon)[#text(size: 11pt, fill: rgb("#a43625"))[→]],
          card(3.9cm, [你的站点仓库], [site.toml + content/], rgb("#f3efe6"), rgb("#6e6558")),
          align(horizon)[#text(size: 11pt, fill: rgb("#a43625"))[→]],
          card(3.8cm, [GitHub Actions], [uv sync + cianel build], rgb("#f3efe6"), rgb("#6e6558")),
          align(horizon)[#text(size: 11pt, fill: rgb("#a43625"))[→]],
          card(3.6cm, [GitHub Pages], [纯 HTML / SVG / RSS], rgb("#faf5eb"), rgb("#2f6f62")),
        )
      ]
    ]
  ],
  caption: [从核心引擎到 GitHub Pages 的双仓库解耦部署链路。],
) <fig:zh-dual-repo>

如 @fig:zh-dual-repo 所示：`cianel` 存放构建引擎、内置插件、`@cianel/*` Typst 包和 `qianmo` / `cactus` 主题；你的站点仓库只保留 `site.toml`、`content/`、可选 `themes/override/`、`plugins/`、`packages/` 与 CI 工作流。

== 3. 5 分钟创建站点

1. 打开 #link("https://github.com/zhw31/cianel-template")[`zhw31/cianel-template`]，点击 *Use this template → Create a new repository*。
   - 个人主页建议命名为 `<你的用户名>.github.io`；
   - 项目文档站可命名为任意仓库名（如 `notes`）。
2. 克隆仓库、安装依赖并自检：

```bash
git clone https://github.com/<you>/<your-repo>.git
cd <your-repo>
uv sync
uv run cianel doctor
```

`cianel doctor` 会检查 Python、Typst、`uv`、Pagefind、解析后的 `site_url`、启用的订阅源、已加载插件以及包挂载台（`@cianel/core:0.1.0`、`@cianel/compat:0.1.0`）。

#callout(title: "独立部署到 GitHub Actions 前注意", type: "warn")[
  本地联调时 `pyproject.toml` 指向 `../cianel`。推送到独立 GitHub Actions 部署前，请将 `[tool.uv.sources]` 切换为：
  ```toml
  [tool.uv.sources]
  cianel = { git = "https://github.com/zhw31/cianel.git", tag = "v0.1.0" }
  ```
  并重新运行 `uv lock`。
]

== 4. 本地实时预览与生产构建

```bash
uv run cianel dev                # 单命令 SSE 实时预览（含本地文档库与草稿，CSS 热更）
uv run cianel build --local      # 构建完整本地文档库（含 [LOCAL]/[DRAFT] 标记）
uv run cianel build --profile    # 生产构建至 _site/（仅公开页面 + 按需开启的 PDF）
```

`cianel dev` 会读取 `site.toml` 的 `[dev]` 默认值（`127.0.0.1:4173`），自动包含 `draft: true` 草稿与仅本地可见目录（标记 `[LOCAL]`），监听 `content/`、`themes/`、`plugins/`、`packages/`、`site.toml` 与 `.cianelignore`。

== 5. 将文档模板替换为你的个人博客

由于 `cianel-template` 内置了完整中英文文档作为示例，开始写自己的博客时只需清空两个文档目录：

```bash
rm -rf content/docs content/zh content/_draft-example.typ
uv run cianel new doc content/writing/first-post.typ --title "第一篇文章"
```

随后按需修改 `site.toml` 中的 `[site]`、`[profile]`、`[[nav]]` 与 `[license]`。

== 6. 部署到 GitHub Pages

1. 保持 `site.toml` 中的 `[site].url = "auto"`。在 GitHub Actions 环境中 Cianel 会自动解析 `GITHUB_REPOSITORY`：
   - `alice/alice.github.io` → `https://alice.github.io`
   - `alice/notes` → `https://alice.github.io/notes`（自动启用 `base_path` 子路径前缀！）
   - 配置了 `CNAME` 文件（例如 `blog.example.com`）→ `https://blog.example.com`。
2. 在仓库 *Settings → Pages → Build and deployment → Source* 中选择 *GitHub Actions*。
3. 推送至 `main` 分支：

```bash
git add .
git commit -m "chore: configure site"
git push
```

`.github/workflows/deploy.yml` 会自动缓存 `.cianel-cache` 与 `~/.cache/typst/packages`，执行 `uv sync --frozen`、`uv run cianel sync-packages`、`uv run cianel build --profile` 并发布 `_site/`（含 `404.html`、`.nojekyll` 与订阅源）。

== 7. 零冲突上游升级

`.github/workflows/update.yml` 提供两种手动触发模式：

- *`engine` 模式（推荐）：* 仅执行 `uv lock --upgrade-package cianel` 并创建 PR，完全不触碰 `content/`、`site.toml`、`plugins/` 或 `themes/override/`。
- *`template` 模式（按需）：* 通过 `actions-template-sync` 同步工作流或骨架更新，`.github/.templatesyncignore` 自动保护 `content/**`、`site.toml`、`uv.lock`、`packages/**`、`plugins/**`、`themes/override/**` 与 `.cianelignore`。

下一章：#link("/zh/guide/02-writing-and-typst/")[写作指南与元素实测 →]
