# qianmo (浅墨)

Default HCI & academic reading theme for [`Cianel`](https://github.com/zhw31/cianel) `v0.1.0`. Extends the shared internal `_base` theme (`theme.toml`: `extends = "_base"`), layering only APCA-calibrated color tokens and ScholarPhi/alphaXiv-inspired reading enhancements with zero duplicated templates.

## HCI & Reading Science Foundations

- **Symmetric 3-Track Center-Locked Shell:** Every page (home, archive, standalone page, essay, or dense course collection) locks its header, main column, and footer to the exact same center axis (`--rail-w | --stage-w | --rail-w` at `>= 1140px`), scaling smoothly across `1280px`–`2560px+` ultrawide monitors via fluid CSS `clamp()` tokens and root typography (`clamp(100%, 87.5% + 0.16vw, 118.75%)`). Adding or removing margin notes or navigation rails never shifts the body text horizontally.
- **Unified Multi-Level Accordion:** Collection folder trees and nested `h2`–`h4` heading outlines merge into one calm, sticky left-rail accordion (`<details>`). Clicking a heading link navigates without collapsing its group; long documents (`> 12` headings) auto-collapse inactive sections and expand the active branch via ScrollSpy.
- **Perceptual Contrast (APCA-Calibrated OKLCH):** Warm xuan-paper light mode (`oklch(97.3% 0.009 84)`) and anti-halation charcoal dark mode (`oklch(19.2% 0.007 72)`) calibrated to avoid pure `#000`/`#fff` glare during long sessions.
- **Zero-Context-Switch Reference Previews (ScholarPhi / alphaXiv-inspired):** Hovering or focusing bibliography citations (`@citekey`) and figure/table/equation cross-references opens a floating preview card inside viewport bounds.
- **Progressive Disclosure & Zero-Shift Focus Mode:** Unobtrusive `Focus` Zen mode toggle (`Z`) fades peripheral header/rail chrome via `opacity`/`visibility` with zero horizontal reflow, paired with code copy buttons and clickable heading `#` permalink anchors. Fonts are configured strictly in `site.toml` (`[theme] prose_font` and `[theme.fonts]`).
- **Tufted Wide-Screen Margin Notes:** Footnotes, `#marginnote`, and figure/table captions float cleanly in the right rail on wide screens (`>= 1140px`) with subtle hairline guides, and collapse behind tap-friendly superscript pills on mobile.

## Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Ctrl/Cmd + K` | Open global search dialog |
| `Z` | Toggle Focus (Zen) reading mode |
| `←` / `→` / `Space` | Navigate SVG slide deck pages |
| `F` | Toggle fullscreen on SVG slide deck |
| `Esc` | Dismiss search, popover, or mobile menu |

## Public CSS Token Interface

Override any of these 7 OKLCH semantic variables in `site.toml` (`[theme.colors.light/dark]`) or `themes/override/override.css`:

`--color-global-bg` · `--color-global-text` · `--color-muted` · `--color-link` · `--color-accent` · `--color-accent-2` · `--color-quote`

Layout tokens (optional overrides in `[theme.layout]`): `--stage-w` (alias `stage_width` or `content_max_width`), `--rail-w` (alias `rail_width` or `margin_width`), `--rail-gap` (alias `rail_gap` or `margin_gap`), `--prose-line-height`.

## Acknowledgements

`qianmo` (浅墨) owes much to the people behind these projects. Thank you for sharing your work.

- **[Astro Theme Cactus](https://github.com/chrismwilliams/astro-theme-cactus)** — for showing how calm and enduring a minimalist personal site can be, inspiring the restrained layout skeleton and 7-variable OKLCH palette interface behind `qianmo`.
- **[Tufted-Blog-Template](https://github.com/Yousa-Mirage/Tufted-Blog-Template)** — for its lightweight Python and Typst workflow, Tufte-style margin notes, and thoughtful approach to keeping templates up to date.
- **[LXGW WenKai (`霞鹜文楷`)](https://github.com/lxgw/LxgwWenKai)** (SIL OFL-1.1) — for the warm, open-source Chinese–English reading typeface used in UI and prose.
- **[Maple Font (`Maple Mono NF CN`)](https://github.com/subframe7536/maple-font)** — for making code and mixed Chinese–English text a pleasure to read.
- **[ScholarPhi](https://doi.org/10.1145/3411764.3445648)** (Head et al., CHI 2021) and **[alphaXiv](https://www.alphaxiv.org/)** — for inspiring Qianmo's reference previews, which let readers follow a citation without losing their place.
