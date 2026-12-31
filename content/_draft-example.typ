#import "@cianel/core:0.1.0": doc

#show: doc.with(
  title: "Draft Example: Invisible in Production",
  date: "2026-12-31",
  tags: ("Docs/Guide",),
  draft: true,
)

This file sets `draft: true`, so it appears during `uv run cianel dev` (and `cianel build --with-drafts`) while staying completely excluded from production builds, `/archive/`, `/tags/`, `/search-index.json`, and RSS/Atom feeds.

Remove `draft: true` — or run `uv run cianel publish content/_draft-example.typ --mark-published` — when you are ready to publish.
