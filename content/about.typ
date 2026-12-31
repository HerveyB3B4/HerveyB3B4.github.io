#import "@cianel/core:0.1.0": page

#show: page.with(
  title: "About · 关于",
  date: "2026-12-31",
  license: false,
)

*Cianel（浅墨）* is a fast, plugin-extensible static personal homepage and technical blog engine built on *Typst 0.15+* and Python (`uv`).

This repository (`cianel-template`) serves two roles at once:

1. *Official Bilingual Documentation Site* — deployed directly to GitHub Pages, with complete #link("/docs/")[English Documentation] and #link("/zh/")[简体中文文档] demonstrating every feature live in `.typ`.
2. *GitHub Template Starter* — click *Use this template* to spin up your own personal site. Replace `content/docs/` and `content/zh/` with your own notes, edit `site.toml`, and push to `main`.

== Turning This Repo Into Your Own Site

```bash
rm -rf content/docs content/zh content/_draft-example.typ
uv run cianel new doc writing/hello-world.typ --title "Hello World"
uv run cianel dev
```

For standalone GitHub Actions deployment, choose either published source in `pyproject.toml` and run `uv lock`:

- *Option 1 (PyPI):* once `cianel` is published to PyPI, remove the `[tool.uv.sources]` block and pin `cianel>=0.1.0` in `[project].dependencies`.
- *Option 2 (Git tag):* point `[tool.uv.sources]` to the tagged release:

```toml
[tool.uv.sources]
cianel = { git = "https://github.com/zhw31/cianel.git", tag = "v0.1.0" }
```

== Links

- #link("/docs/")[English Documentation] · #link("/zh/")[简体中文文档]
- #link("/docs/slides/deck-demo/")[English Slide Deck Demo] · #link("/zh/slides/deck-demo/")[中文幻灯片演示]
- #link("https://github.com/zhw31/cianel")[Cianel Engine on GitHub] · #link("https://github.com/zhw31/cianel-template")[Template Repository]
- #link("/rss.xml")[RSS 2.0 Feed] · #link("/atom.xml")[Atom 1.0 Feed]

== Acknowledgements · 致谢

Cianel owes much to the people behind these projects. Thank you for sharing your work.

- #link("https://github.com/typst/typst")[*Typst*] — for reimagining modern typesetting with native speed, expressive scripting, and evolving HTML/MathML support that makes technical prose and mathematics a joy to write.
- #link("https://github.com/chrismwilliams/astro-theme-cactus")[*Astro Theme Cactus*] — for showing how calm and enduring a minimalist personal site can be, inspiring the restrained layout skeleton and 7-variable OKLCH palette interface behind `cactus` and `qianmo`.
- #link("https://github.com/Yousa-Mirage/Tufted-Blog-Template")[*Tufted-Blog-Template*] — for its lightweight Python and Typst workflow, Tufte-style margin notes, and thoughtful approach to keeping templates up to date.
- #link("https://github.com/lxgw/LxgwWenKai")[*LXGW WenKai (`霞鹜文楷`)*] (SIL OFL-1.1) — for the warm, open-source Chinese–English reading typeface used in UI and prose.
- #link("https://github.com/subframe7536/maple-font")[*Maple Font (`Maple Mono NF CN`)*] — for making code and mixed Chinese–English text a pleasure to read.
- #link("https://github.com/touying-typ/touying")[*Touying*] — for nurturing Typst's presentation ecosystem and exploring interactive web slides.
- #link("https://doi.org/10.1145/3411764.3445648")[*ScholarPhi*] (Head et al., CHI 2021) and #link("https://www.alphaxiv.org/")[*alphaXiv*] — for inspiring Qianmo's reference previews, which let readers follow a citation without losing their place.

感谢以下项目的作者与维护者。Cianel（浅墨）的许多设计，都受到了你们的启发。

== License

Template skeleton & documentation: MIT License. The content license of your own site is configured independently via `[license]` in `site.toml`.
