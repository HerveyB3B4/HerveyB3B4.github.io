#import "@cianel/core:0.1.0": doc, callout
#import "@cianel/compat:0.1.0": compat-frame

#show: doc.with(
  title: "Getting Started & Deployment",
  date: "2026-12-30",
  order: 1,
  tags: ("Docs/Guide",),
  summary: "Prerequisites, decoupled dual-repo architecture, local preview, GitHub Pages, and zero-conflict upgrades.",
)

_English · #link("/zh/guide/01-getting-started/")[阅读简体中文版本 →]_

This chapter takes you from zero to a live GitHub Pages site powered by *Cianel* and *Typst 0.15+*.

== 1. Prerequisites

#table(
  columns: (auto, auto, 1fr),
  table.header([Tool], [Version], [Purpose]),
  [*Python*], [`>= 3.11`], [Runs the lightweight `cianel` micro-kernel (`jinja2`, `watchfiles`)],
  [*`uv`*], [Latest], [Fast Python dependency management and CLI runner],
  [*`typst`*], [`>= 0.15.0`], [Native HTML/MathML, `--deps`, SVG slides, and opt-in PDF downloads],
)

*Windows (PowerShell):*
```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
winget install --id Typst.Typst
```

*macOS (Homebrew):*
```bash
brew install uv typst
```

*Linux:*
```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
# Install Typst >= 0.15 from GitHub releases or your package manager
```

Verify both executables:

```bash
typst --version   # Expect typst 0.15.x or newer
uv --version
```

== 2. Decoupled Dual-Repo Architecture

Cianel separates engine upgrades from your personal writing so pulling a new release never creates merge conflicts inside `content/`:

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
          card(3.7cm, [cianel], [engine + themes + \@cianel/\*], rgb("#faf5eb"), rgb("#a43625")),
          align(horizon)[#text(size: 11pt, fill: rgb("#a43625"))[→]],
          card(3.9cm, [your-site], [site.toml + content/], rgb("#f3efe6"), rgb("#6e6558")),
          align(horizon)[#text(size: 11pt, fill: rgb("#a43625"))[→]],
          card(3.8cm, [GitHub Actions], [uv sync + cianel build], rgb("#f3efe6"), rgb("#6e6558")),
          align(horizon)[#text(size: 11pt, fill: rgb("#a43625"))[→]],
          card(3.6cm, [GitHub Pages], [pure HTML / SVG / RSS], rgb("#faf5eb"), rgb("#2f6f62")),
        )
      ]
    ]
  ],
  caption: [Decoupled dual-repo pipeline from source engine to deployed GitHub Pages.],
) <fig:dual-repo>

See @fig:dual-repo: `cianel` holds the build engine, built-in plugins, `@cianel/*` Typst packages, and built-in themes (`qianmo`, `cactus`). Your repo (created from `cianel-template`) owns only `site.toml`, `content/`, optional `themes/override/`, `plugins/`, `packages/`, and CI workflows.

== 3. Create Your Site in 5 Minutes

1. Open #link("https://github.com/zhw31/cianel-template")[`zhw31/cianel-template`] and click *Use this template → Create a new repository*.
   - For a personal homepage, name it `<your-username>.github.io`.
   - For a project site, name it anything (for example `notes`).
2. Clone your repo, install dependencies, and run the environment check:

```bash
git clone https://github.com/<you>/<your-repo>.git
cd <your-repo>
uv sync
uv run cianel doctor
```

`cianel doctor` verifies Python, Typst, `uv`, Pagefind, resolved `site_url`, enabled feeds, loaded plugins, and staged packages (`@cianel/core:0.1.0`, `@cianel/compat:0.1.0`).

#callout(title: "Standalone GitHub Actions pin", type: "warn")[
  For local monorepo development, `pyproject.toml` points to `../cianel`. Before pushing to standalone GitHub Actions, switch `[tool.uv.sources]` to:
  ```toml
  [tool.uv.sources]
  cianel = { git = "https://github.com/zhw31/cianel.git", tag = "v0.1.0" }
  ```
  and regenerate `uv.lock` with `uv lock`.
]

== 4. Local Live Preview & Production Build

```bash
uv run cianel dev                # Single-command SSE live preview (includes local-only & drafts)
uv run cianel build --local      # Build full local vault into _site/ with [LOCAL]/[DRAFT] badges
uv run cianel build --profile    # Production build into _site/ (public pages + opt-in PDFs only)
```

`cianel dev` reads `[dev]` from `site.toml` (`127.0.0.1:4173` by default), includes `draft: true` and local-only folders (`[LOCAL]`) so your repo works as a complete local knowledge base, watches `content/`, `themes/`, `plugins/`, `packages/`, `site.toml`, and `.cianelignore`, and hot-swaps CSS changes without refreshing the page.

== 5. Replacing the Docs With Your Own Content

Since `cianel-template` ships this full bilingual manual as starter content, clear the two documentation folders once you are ready to publish your own blog:

```bash
rm -rf content/docs content/zh content/_draft-example.typ
uv run cianel new doc content/writing/first-post.typ --title "First Post"
```

Then update `[site]`, `[profile]`, `[[nav]]`, and `[license]` in `site.toml`.

== 6. Deploy to GitHub Pages

1. Leave `url = "auto"` under `[site]` in `site.toml`. In GitHub Actions, Cianel inspects `GITHUB_REPOSITORY` automatically:
   - `alice/alice.github.io` → `https://alice.github.io`
   - `alice/notes` → `https://alice.github.io/notes` (automatically prefixes subpath URLs via `base_path`!)
   - With a custom domain `CNAME` file (`blog.example.com`) → `https://blog.example.com`.
2. In your repository settings, navigate to *Settings → Pages → Build and deployment → Source* and choose *GitHub Actions*.
3. Push to `main`:

```bash
git add .
git commit -m "chore: configure site"
git push
```

`.github/workflows/deploy.yml` caches `.cianel-cache` and `~/.cache/typst/packages`, executes `uv sync --frozen`, `uv run cianel sync-packages`, and `uv run cianel build --profile`, then publishes `_site/` (including `404.html`, `.nojekyll`, and feeds).

== 7. Upgrading Without Merge Conflicts

`.github/workflows/update.yml` offers two manual dispatch modes:

- *`engine` mode (recommended):* Runs `uv lock --upgrade-package cianel` and opens a PR. Never touches `content/`, `site.toml`, `plugins/`, or `themes/override/`.
- *`template` mode (occasional):* Pulls workflow/skeleton changes via `actions-template-sync`, while `.github/.templatesyncignore` protects `content/**`, `site.toml`, `uv.lock`, `packages/**`, `plugins/**`, `themes/override/**`, and `.cianelignore`.

Next: #link("/docs/guide/02-writing-and-typst/")[Writing & Typst Showcase →]
