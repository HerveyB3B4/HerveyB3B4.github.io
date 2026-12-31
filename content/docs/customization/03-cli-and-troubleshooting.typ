#import "@cianel/core:0.1.0": doc

#show: doc.with(
  title: "CLI Reference & Troubleshooting",
  date: "2026-12-25",
  order: 3,
  tags: ("Docs/CLI",),
  summary: "All 7 Cianel CLI commands and flags plus solutions to common Typst, font, RSS, search, slide, and Windows issues.",
)

_English · #link("/zh/customization/03-cli-and-troubleshooting/")[阅读简体中文版本 →]_

Global option: **`--root <dir>`** (default `.`) can precede any subcommand, e.g. `uv run cianel --root ./my-site build`.

== 1. Subcommand Reference

=== `cianel build`
Build the static site into `_site/` (public pages plus any opt-in `pdf: true` downloads by default).

#table(
  columns: (auto, 1fr),
  table.header([Flag], [Description]),
  [`--mode {auto,parallel,bundle}`], [Override `[build].compiler_mode`],
  [`-j, --jobs N`], [Override worker thread count],
  [`--no-cache`], [Clear `.cianel-cache` before building],
  [`--clean`], [Remove `_site/` before building],
  [`--local` / `--with-drafts`], [Include local-only folders (`[LOCAL]`) and `draft: true` docs (`[DRAFT]`)],
  [`--only PATH [...]`], [Compile only selected files or folders],
  [`--changed` / `--since REF`], [Compile only git-changed files],
  [`--site-url URL`], [Override canonical `site.url` for feeds and permalinks],
  [`--profile`], [Print per-stage timing breakdown],
)

=== `cianel dev`
Start the `watchfiles` + SSE live preview server (includes local-only vault & drafts, CSS hot swap). Flags: `--host ADDR`, `--port PORT`, `--with-search`, `--open`.

=== `cianel publish <paths...>`
Compile-verify targets, collect repo-local Typst `--deps`, and commit only those files. Flags: `-m, --message MSG`, `--mark-published`, `--push`, `--dry-run`.

=== Other Commands

#table(
  columns: (auto, 1fr),
  table.header([Command], [Description]),
  [`cianel new <doc\|slide\|page> <path>`], [Scaffold a new `.typ` document (optional `--title TITLE`)],
  [`cianel sync-packages`], [Clone or update `[[typst.local_packages]]` (`--update`, `--dry-run`)],
  [`cianel cache <stats\|clear\|prune>`], [Inspect cache size, wipe cache, or remove stale entries],
  [`cianel doctor [--json]`], [Report Python, Typst, `uv`, Pagefind, `site_url`, `publish_mode`, `pdf_default`, feeds, plugins, and staged packages],
)

== 2. Troubleshooting & FAQ

- *Typst HTML export errors:* Cianel requires *Typst `>= 0.15.0`* for native MathML, `--deps-format json`, and `bundle` export. Upgrade if `typst --version` is older.
- *CJK glyphs missing in SVG slides or exported PDFs:* HTML pages load `Maple Mono NF CN` via webfont CSS, while SVG slides and opt-in PDFs enable system fonts automatically. On minimal Linux CI runners, install `fonts-noto-cjk` or set `[typst].font_paths`.
- *Why does `rss.xml` show `https://example.com` locally?* Local shells lack `GITHUB_REPOSITORY` and `CNAME`. Pass `--site-url https://yourname.github.io` locally to verify production feed links; GitHub Actions resolves them automatically.
- *Pagefind not found:* `search.engine = "auto"` seamlessly falls back to the built-in zero-dependency `/search-index.json` (`Ctrl/Cmd+K`).
- *Slide deck didn't use `touying-html`:* Check `touying_html_ready` in `uv run cianel doctor`. Uncomment `touying`, `touying-html`, and its required dependency `@local/zoetrope:0.1.0` (`https://github.com/zral0kh/zoetrope`) in `site.toml`, run `uv run cianel sync-packages`, and ensure the deck imports `touying-html`. On compile failure, Cianel falls back to inline SVG slides.
- *Stale cache after upgrading Typst:* Run `uv run cianel build --no-cache` or `uv run cianel cache clear`.
- *Windows symlink permission errors:* Cianel falls back to NTFS Junctions (`mklink /J`, no admin required) and finally directory copy.
- *Footnote stayed at the bottom instead of the right margin:* By design, footnotes inside `<table>` / `<figcaption>` or containing block elements (`ul`, `ol`, `pre`, `table`, `blockquote`, `figure`, `div`) stay in `<section role="doc-endnotes">` to keep HTML valid.

Previous: #link("/docs/customization/02-plugins-and-ecosystem/")[← Plugins & Ecosystem] · Next: #link("/docs/slides/deck-demo/")[Live Slide Deck Demo →]
