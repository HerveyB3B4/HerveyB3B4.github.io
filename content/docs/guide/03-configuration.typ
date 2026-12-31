#import "@cianel/core:0.1.0": doc, callout

#show: doc.with(
  title: "Configuration Reference (site.toml)",
  date: "2026-12-28",
  order: 3,
  tags: ("Docs/Guide", "Config"),
  summary: "Every active section and key in site.toml, automatic RSS/Atom/Sitemap URL detection, and Giscus comments.",
)

_English · #link("/zh/guide/03-configuration/")[阅读简体中文版本 →]_

Every setting in Cianel lives in one self-documenting **`site.toml`** at your site root. There are no dead flags: every key below maps directly to runtime behavior in `src/cianel/config.py`, plugins, or templates.

== 1. `[site]` — Identity & Brand

#table(
  columns: (auto, auto, auto, 1fr),
  table.header([Key], [Type], [Default], [Description]),
  [`title`], [string], [`"Cianel"`], [Header brand text, `<title>`, RSS/Atom title],
  [`author`], [string], [`"Author"`], [Default author for footer, Atom, and license notice],
  [`description`], [string], [default text], [Meta description and RSS channel description],
  [`url`], [string], [`"auto"`], [Canonical URL (see auto-detection priority below)],
  [`base_path`], [string], [`""`], [Optional subpath prefix (e.g. `"/notes"`); forced `""` in `cianel dev`],
  [`lang`], [string], [`"en"`], [`<html lang="...">` and RSS `<language>`],
  [`favicon`], [string], [`""`], [Override adaptive SVG `/assets/favicon.svg`],
  [`logo`], [string], [`""`], [Custom avatar/logo path or URL replacing default 3D SVG emblem],
  [`handle`], [string], [`""`], [Optional user ID pill beside site title (e.g. `"@zhw31"`)],
)

== 2. `[profile]`, `[home]`, `[[nav]]` & `[footer]`

- `[profile]`: `headline`, `bio`, `[[profile.links]]` (`label`, `icon`: `github | scholar | cv | mail | rss`, `href`), and `[[profile.projects]]` (`name`, `href`, `desc`).
- `[home]`: `recent_limit` (`8`), `top_tags_limit` (`10`), `recent_heading`, `projects_heading`.
- `[[nav]]`: list of `{ label, href }` items in header (mirrored in footer when `footer.show_nav = true`).
- `[footer]`: `show_nav` (`true`), `show_rss` (`true`), `show_powered_by` (`true`), `extra_text` (`""`).

== 3. `[license]` — Copyright Notice

#table(
  columns: (auto, auto, 1fr),
  table.header([Key], [Default], [Description]),
  [`enabled`], [`true`], [Global toggle for per-page license box and footer link],
  [`name`], [`"CC BY-NC-SA 4.0"`], [License label (template sets `"MIT"`)],
  [`url`], [CC BY-NC-SA URL], [License hyperlink],
  [`author`], [`""`], [Overrides `site.author` when non-empty],
  [`notice`], [default template], [`{license}` is replaced with the linked license name],
  [`show_permalink`], [`true`], [Show click-to-copy canonical permalink button],
)

Override per document with `license: false`, `license: "MIT"`, or a dictionary containing `name`, `url`, `author`, and `notice`.

== 4. `[feeds]` — Auto RSS, Atom, Sitemap & `robots.txt`

#table(
  columns: (auto, auto, 1fr),
  table.header([Key], [Default], [Description]),
  [`enabled`], [`true`], [Master toggle for all feed and SEO outputs],
  [`rss` / `rss_path`], [`true` / `"rss.xml"`], [RSS 2.0 with `xmlns:atom`, `rel="self"`, `pubDate`, `<category>`, `isPermaLink="true"`],
  [`atom` / `atom_path`], [`true` / `"atom.xml"`], [Atom 1.0 with `rel="self"`, `<author>`, `<category>`],
  [`sitemap`], [`true`], [Emit `sitemap.xml`],
  [`robots`], [`true`], [Emit `robots.txt` (adds `Sitemap:` line when `sitemap = true`)],
  [`limit`], [`30`], [Max items in RSS/Atom (`0` = unlimited)],
  [`full_content`], [`false`], [Embed full HTML in `<content:encoded>` / `<content type="html">`],
  [`include_types`], [`[]`], [Restrict feeds to selected types (empty = all feed-eligible types)],
  [`exclude_tags`], [`[]`], [Case-insensitive tag names excluded from feeds],
  [`exclude_paths`], [`[]`], [Glob patterns relative to `content/` excluded from feeds],
)

Feed item descriptions fall back cleanly: `summary` → `tldr` → cached `plain_excerpt`.

=== Automatic Site URL Resolution Order

When `site.url = "auto"`, `resolve_site_url()` evaluates in this exact order:

1. CLI flag `cianel build --site-url https://...` or env var `CIANEL_SITE_URL`
2. Explicit non-placeholder `site.url` (not `""`, `"auto"`, `https://example.com`, or `https://example.github.io`)
3. First non-empty line in `CNAME` (`<root>/CNAME` or `<content_dir>/CNAME`) → `https://<domain>`
4. GitHub Actions `GITHUB_REPOSITORY`: `owner/owner.github.io` → `https://owner.github.io`, `owner/repo` → `https://owner.github.io/repo`
5. Fallback: `https://example.com`

Run `uv run cianel doctor` to inspect the active `site_url` and feed toggles.

== 5. `[theme]` — Theme, Config-Only Fonts & Inline CSS

#table(
  columns: (auto, auto, 1fr),
  table.header([Key], [Default], [Description]),
  [`name`], [`"qianmo"`], [Built-in `"qianmo"` or `"cactus"`, or local `./themes/<name>/`],
  [`color_mode`], [`"auto"`], [`"auto"` (OS preference) \| `"light"` \| `"dark"`],
  [`prose_font`], [`"sans"`], [`"sans"` \| `"serif"` \| `"mono"` (no in-page switcher)],
  [`margin_notes`], [`true`], [Tufted right-margin footnotes & captions on wide screens],
  [`override_css`], [`"themes/override/override.css"`], [Level 1b CSS override file],
  [`override_templates`], [`"themes/override/templates"`], [Level 2 Jinja2 overlay directory],
)

Sub-tables injected into `<style id="cianel-config-theme">`:
- `[theme.fonts]`: `webfont_css`, optional `ui`, `prose`, `mono`, `sans`, `serif`, `math`.
- `[theme.colors.light]` & `[theme.colors.dark]`: `bg`, `text`, `muted`, `link`, `accent`, `accent_2`, `quote`.
- `[theme.layout]`: `stage_width` (alias `content_max_width`), `rail_width` (alias `margin_width`), `rail_gap` (alias `margin_gap`), `prose_line_height`.

#callout(title: "Config-only typography", type: "tip")[
  Fonts are controlled strictly from `site.toml` so readers see one consistent, author-chosen reading surface with zero layout flicker or localStorage override buttons.
]

== 6. `[build]`, `[dev]`, `[publish]` & `[typst]`

- *`[build]`*: `content_dir` (`"content"`), `out_dir` (`"_site"`), `cache_dir` (`".cianel-cache"`), `compiler_mode` (`"parallel"` | `"auto"` | `"bundle"`), `bundle_threshold` (`32`), `bundle_batch_size` (`24`), `jobs` (`0` = CPU count), `clean` (`false`), `with_drafts` (`false`), `pdf` (`false` — global default for `↓ PDF` download button).
- *`[dev]`*: `host` (`"127.0.0.1"`), `port` (`4173`, auto-increments if busy), `open_browser` (`false`), `with_search` (`false`).
- *`[publish]`*: `default_publish` (`true` = blacklist), `local_only` (`["_wip/**", "**/local/**", "**/private/**"]` — visible in `dev` / `--local` with `[LOCAL]`, omitted in prod), `include` (`[]`), `exclude` (`[]` — hard scan-ignore), `ignore_file` (`".cianelignore"`).
- *`[typst]`*: `binary` (`"typst"`), `use_system_fonts` (`false` in defaults; template enables `true` for CJK inline SVGs & PDFs), `font_paths` (`[]`), `features` (`["html"]`), `extra_inputs` (`{}`), and `[[typst.local_packages]]` (`namespace`, `name`, `version`, `git`, `ref`).

== 7. `[types.<name>]` & `[plugins.*]`

Declare zero-code content types with `[types.digest]` (`extensions`, `template`, `mode`, `emit_cover`, `index_in_archive`, `index_in_tags`, `index_in_search`, `index_in_feeds`).

Built-in plugin sections: `[plugins.docs]` (`auto_tree = true`), `[plugins.slides]` (`mode = "touying_html"`, `emit_cover = false`, `cover_ppi = 144`), `[plugins.archive]`, `[plugins.tags]` (`separator = "/"`, `min_count = 1`, `related_count = 5`), `[plugins.search]` (`engine = "auto"`), `[plugins.backlinks]`, and `[plugins.comments]` (Giscus).

=== Enabling Giscus Comments

1. Enable GitHub Discussions on your repo and install the #link("https://github.com/apps/giscus")[Giscus app].
2. Copy `repo`, `repo_id`, `category`, and `category_id` from #link("https://giscus.app/")[giscus.app].
3. Paste them under `[plugins.comments]` and set `enabled = true`.
4. Suppress comments on any individual page with `comments: false`.

Previous: #link("/docs/guide/02-writing-and-typst/")[← Writing & Typst Showcase] · Next: #link("/docs/customization/01-theming-and-layout/")[Theming & Layout →]
