<div align="center">

# cianel-template

**Official bilingual documentation site & starter template for [`Cianel`](https://github.com/zhw31/cianel) (浅墨)**

*Built with Cianel itself: read the complete **English** & **简体中文** manual live on GitHub Pages, or click **Use this template** to launch your own Typst 0.15+ personal homepage and technical blog in minutes.*

<p>
  <a href="./README.md"><strong>English</strong></a> ·
  <a href="./README_zh.md">简体中文</a>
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
    <img alt="cianel-template live bilingual docs preview" src="./docs/assets/preview-light.png" width="760">
  </picture>
</p>

## Bilingual Documentation Index

Every chapter is written in native Typst (`.typ`) and serves simultaneously as documentation and a live demonstration:

| Chapter | English | 简体中文 |
| :--- | :--- | :--- |
| Overview & Roadmap | [`content/docs/index.typ`](./content/docs/index.typ) | [`content/zh/index.typ`](./content/zh/index.typ) |
| Getting Started & Deployment | [`guide/01-getting-started.typ`](./content/docs/guide/01-getting-started.typ) | [`guide/01-getting-started.typ`](./content/zh/guide/01-getting-started.typ) |
| Writing & Typst Showcase | [`guide/02-writing-and-typst.typ`](./content/docs/guide/02-writing-and-typst.typ) | [`guide/02-writing-and-typst.typ`](./content/zh/guide/02-writing-and-typst.typ) |
| Configuration (`site.toml`) | [`guide/03-configuration.typ`](./content/docs/guide/03-configuration.typ) | [`guide/03-configuration.typ`](./content/zh/guide/03-configuration.typ) |
| Theming & Responsive Layout | [`customization/01-theming-and-layout.typ`](./content/docs/customization/01-theming-and-layout.typ) | [`customization/01-theming-and-layout.typ`](./content/zh/customization/01-theming-and-layout.typ) |
| Plugins & Typst Ecosystem | [`customization/02-plugins-and-ecosystem.typ`](./content/docs/customization/02-plugins-and-ecosystem.typ) | [`customization/02-plugins-and-ecosystem.typ`](./content/zh/customization/02-plugins-and-ecosystem.typ) |
| CLI Reference & Troubleshooting | [`customization/03-cli-and-troubleshooting.typ`](./content/docs/customization/03-cli-and-troubleshooting.typ) | [`customization/03-cli-and-troubleshooting.typ`](./content/zh/customization/03-cli-and-troubleshooting.typ) |
| Interactive Slide Deck Demo | [`slides/deck-demo.typ`](./content/docs/slides/deck-demo.typ) | [`slides/deck-demo.typ`](./content/zh/slides/deck-demo.typ) |
| Paper Reading Note Demo | [`slides/paper-note-demo.typ`](./content/docs/slides/paper-note-demo.typ) | [`slides/paper-note-demo.typ`](./content/zh/slides/paper-note-demo.typ) |

## Start Your Own Site in 3 Steps

1. Click **[Use this template](https://github.com/zhw31/cianel-template/generate)** and clone your new repository (e.g. `<username>.github.io`).
2. Clear the bundled docs and scaffold your first post:
   ```bash
   rm -rf content/docs content/zh content/_draft-example.typ
   uv run cianel new doc writing/hello-world.typ --title "Hello World"
   ```
   Remove `draft: true` from the generated file when you are ready to publish it.
3. Edit [site.toml](./site.toml) (`title`, `bio`, `logo`, `handle`, `[[nav]]`, `[license]`, `[feeds]`), enable **GitHub Actions** under **Settings → Pages**, and push to `main`.

> **Note:** For standalone GitHub Actions deployment, switch `[tool.uv.sources]` in [pyproject.toml](./pyproject.toml) from the local editable path to `cianel = { git = "https://github.com/zhw31/cianel.git", tag = "v0.1.0" }` and run `uv lock`.

## Local Workflow

Requirements: Python `>= 3.11`, [`uv`](https://docs.astral.sh/uv/), and [`typst >= 0.15`](https://github.com/typst/typst).

```bash
uv sync                        # Install Cianel and dependencies
uv run cianel doctor           # Check Typst version, plugins, URL, and package stage
uv run cianel dev              # Live preview server (includes local vault & drafts, CSS hot swap)
uv run cianel build --local    # Full local vault build into _site/ with [LOCAL]/[DRAFT] badges
uv run cianel build --profile  # Production build into _site/ (public pages + opt-in pdf: true downloads)
```

## Repository Layout

```text
.
├── pyproject.toml                 # Declares dependency on cianel only
├── site.toml                      # All-in-one config: profile, logo/handle, feeds, theme, plugins
├── .cianelignore                  # Ignore private or scratch directories
├── themes/override/override.css   # Reskin all 7 OKLCH tokens with zero merge conflicts
├── plugins/                       # Drop-in local Python plugins
├── packages/                      # Drop-in local Typst packages / WASM plugins
├── content/
│   ├── about.typ                  # Standalone bilingual About page (type: "page")
│   ├── _draft-example.typ         # Draft example excluded from production builds
│   ├── local/                     # Local-only vault demo (`publish = false`, [LOCAL] in dev)
│   ├── docs/                      # Complete English docs tree (tree_root = true)
│   │   ├── guide/                 # Getting started, writing showcase, site.toml reference
│   │   ├── customization/         # Theming/layout, plugins/ecosystem, CLI/troubleshooting
│   │   └── slides/                # Live 4-slide SVG deck & paper reading note demos
│   └── zh/                        # Complete 简体中文 docs tree (tree_root = true)
│       ├── guide/
│       ├── customization/
│       └── slides/
└── .github/
    ├── .templatesyncignore        # Protects content/, site.toml, overrides during sync
    └── workflows/
        ├── deploy.yml             # Cached GitHub Pages build & deploy
        └── update.yml             # Upgrade cianel engine or sync template skeleton
```

## Acknowledgements

Cianel owes much to the people behind these projects. Thank you for sharing your work.

- **[Typst](https://github.com/typst/typst)** — for reimagining modern typesetting with native speed, expressive scripting, and evolving HTML/MathML support that makes technical prose and mathematics a joy to write.
- **[Astro Theme Cactus](https://github.com/chrismwilliams/astro-theme-cactus)** — for showing how calm and enduring a minimalist personal site can be, inspiring the restrained layout skeleton and 7-variable OKLCH palette interface behind `cactus` and `qianmo`.
- **[Tufted-Blog-Template](https://github.com/Yousa-Mirage/Tufted-Blog-Template)** — for its lightweight Python and Typst workflow, Tufte-style margin notes, and thoughtful approach to keeping templates up to date.
- **[LXGW WenKai (`霞鹜文楷`)](https://github.com/lxgw/LxgwWenKai)** (SIL OFL-1.1) — for the warm, open-source Chinese–English reading typeface used in UI and prose.
- **[Maple Font (`Maple Mono NF CN`)](https://github.com/subframe7536/maple-font)** — for making code and mixed Chinese–English text a pleasure to read.
- **[Touying](https://github.com/touying-typ/touying)** — for nurturing Typst's presentation ecosystem and exploring interactive web slides.
- **[ScholarPhi](https://doi.org/10.1145/3411764.3445648)** (Head et al., CHI 2021) and **[alphaXiv](https://www.alphaxiv.org/)** — for inspiring Qianmo's reference previews, which let readers follow a citation without losing their place.

## License

Template skeleton & documentation: [MIT](./LICENSE). Your own site's content license is configured independently via `[license]` in `site.toml`.
