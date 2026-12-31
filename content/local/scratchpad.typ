#import "@cianel/core:0.1.0": doc

#show: doc.with(
  title: "Local Scratchpad (Not Published)",
  date: "2026-12-31",
  tags: ("Local",),
)

This folder demonstrates Cianel's **local-vs-public split** via `_meta.toml` (`publish = false`) and `[publish].local_only`.

- During `uv run cianel dev` (or `uv run cianel build --local`), this note appears with a subtle **`[LOCAL]`** badge so your repo doubles as a personal Typst knowledge base.
- During production `uv run cianel build`, it is completely excluded from `_site/`, `/archive/`, `/tags/`, `/search-index.json`, and RSS/Atom feeds.
- Add `publish: true` on any single document inside a local folder to promote just that note to your public blog!
