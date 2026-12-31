<div align="center">

# cianel-template

**[`Cianel（浅墨）`](https://github.com/zhw31/cianel) 官方双语文档站与开箱即用模板仓库**

*由 Cianel 自身实时编译：既是可部署在 GitHub Pages 的完整 **English / 简体中文** 手册与交互演示站，也是点击 **Use this template** 即可创建个人博客的精简模板骨架。*

<p>
  <a href="./README.md">English</a> ·
  <a href="./README_zh.md"><strong>简体中文</strong></a>
</p>

<p>
  <a href="https://github.com/zhw31/cianel-template/generate"><img alt="Use this template" src="https://img.shields.io/badge/Use%20this%20template-GitHub-a63d2f?logo=github"></a>
  <a href="https://github.com/zhw31/cianel"><img alt="Powered by Cianel" src="https://img.shields.io/badge/Engine-Cianel-239dad"></a>
  <a href="https://github.com/typst/typst"><img alt="Typst 0.15+" src="https://img.shields.io/badge/Typst-0.15%2B-239dad?logo=typst&logoColor=white"></a>
  <a href="./LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-6e6558"></a>
</p>

</div>

---

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./docs/assets/preview-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="./docs/assets/preview-light.png">
    <img alt="cianel-template 双语文档首页预览" src="./docs/assets/preview-light.png" width="760">
  </picture>
</p>

## 中英文文档目录

每一章均使用原生 Typst（`.typ`）编写，同时作为使用手册与实测效果演示：

| 章节 | 简体中文 | English |
| :--- | :--- | :--- |
| 总览与阅读路径 | [`content/zh/index.typ`](./content/zh/index.typ) | [`content/docs/index.typ`](./content/docs/index.typ) |
| 快速开始与部署 | [`guide/01-getting-started.typ`](./content/zh/guide/01-getting-started.typ) | [`guide/01-getting-started.typ`](./content/docs/guide/01-getting-started.typ) |
| 写作指南与元素实测 | [`guide/02-writing-and-typst.typ`](./content/zh/guide/02-writing-and-typst.typ) | [`guide/02-writing-and-typst.typ`](./content/docs/guide/02-writing-and-typst.typ) |
| `site.toml` 全量配置参考 | [`guide/03-configuration.typ`](./content/zh/guide/03-configuration.typ) | [`guide/03-configuration.typ`](./content/docs/guide/03-configuration.typ) |
| 主题定制与对称响应布局 | [`customization/01-theming-and-layout.typ`](./content/zh/customization/01-theming-and-layout.typ) | [`customization/01-theming-and-layout.typ`](./content/docs/customization/01-theming-and-layout.typ) |
| 插件系统与 Typst 包生态 | [`customization/02-plugins-and-ecosystem.typ`](./content/zh/customization/02-plugins-and-ecosystem.typ) | [`customization/02-plugins-and-ecosystem.typ`](./content/docs/customization/02-plugins-and-ecosystem.typ) |
| CLI 参考与常见问题排错 | [`customization/03-cli-and-troubleshooting.typ`](./content/zh/customization/03-cli-and-troubleshooting.typ) | [`customization/03-cli-and-troubleshooting.typ`](./content/docs/customization/03-cli-and-troubleshooting.typ) |
| 交互式幻灯片演示 | [`slides/deck-demo.typ`](./content/zh/slides/deck-demo.typ) | [`slides/deck-demo.typ`](./content/docs/slides/deck-demo.typ) |
| 论文精读笔记演示 | [`slides/paper-note-demo.typ`](./content/zh/slides/paper-note-demo.typ) | [`slides/paper-note-demo.typ`](./content/docs/slides/paper-note-demo.typ) |

## 3 步创建你的个人博客

1. 点击 **[Use this template](https://github.com/zhw31/cianel-template/generate)** 创建并克隆你的仓库（如 `<你的用户名>.github.io`）。
2. 清空内置文档目录并新建第一篇文章：
   ```bash
   rm -rf content/docs content/zh content/_draft-example.typ
   uv run cianel new doc writing/hello-world.typ --title "你好，世界"
   ```
   准备发布时，移除新文件中的 `draft: true` 即可。
3. 编辑 [site.toml](./site.toml)（`title`、`bio`、`logo`、`handle`、`[[nav]]`、`[license]`、`[feeds]`），在 **Settings → Pages** 中选择 **GitHub Actions**，推送至 `main` 即可自动上线。

> **提示**：独立在 GitHub Actions 部署前，请将 [pyproject.toml](./pyproject.toml) 中 `[tool.uv.sources]` 切换为 `cianel = { git = "https://github.com/zhw31/cianel.git", tag = "v0.1.0" }` 并重新运行 `uv lock`。

## 本地常用命令

```bash
uv sync                        # 安装依赖
uv run cianel doctor           # 自检 Typst 版本、URL、插件与包挂载台
uv run cianel dev              # 单命令本地实时预览（含本地文档库与草稿，CSS 热更）
uv run cianel build --local    # 构建完整本地库（带 [LOCAL]/[DRAFT] 标记）
uv run cianel build --profile  # 生产构建至 _site/（仅公开页面 + 按需开启的 pdf: true 下载）
```

## 致谢

感谢以下项目的作者与维护者。Cianel（浅墨）的许多设计，都受到了你们的启发。

- **[Typst](https://github.com/typst/typst)** —— 以原生速度、优雅的脚本语言以及持续演进的 HTML/MathML 支持，让技术写作与数学表达回归纯粹与愉悦。
- **[Astro Theme Cactus](https://github.com/chrismwilliams/astro-theme-cactus)** —— 以克制而耐看的极简骨架与 7 变量 OKLCH 配色接口，为 `cactus` 与 `qianmo` 主题奠定了温和沉静的视觉基线。
- **[Tufted-Blog-Template](https://github.com/Yousa-Mirage/Tufted-Blog-Template)** —— 轻量的 Python 与 Typst 构建流程、Tufte 风格的边注，以及模板同步方式，都给了我们许多启发。
- **[LXGW WenKai（霞鹜文楷）](https://github.com/lxgw/LxgwWenKai)**（SIL OFL-1.1）—— 为界面与正文提供温润耐读的开源中英文阅读字体。
- **[Maple Font（`Maple Mono NF CN`）](https://github.com/subframe7536/maple-font)** —— 让代码与中英文混排都清晰、耐读。
- **[Touying](https://github.com/touying-typ/touying)** —— 悉心耕耘 Typst 幻灯片生态，并探索面向网页端的交互式演示路径。
- **[ScholarPhi](https://doi.org/10.1145/3411764.3445648)**（Head 等，CHI 2021）与 **[alphaXiv](https://www.alphaxiv.org/)** —— 启发了浅墨的引用预览功能，让读者不必离开正文就能查阅出处。

## 协议

模板骨架与文档采用 [MIT 协议](./LICENSE)；你自己的站点正文版权可通过 `site.toml` 的 `[license]` 独立配置。
