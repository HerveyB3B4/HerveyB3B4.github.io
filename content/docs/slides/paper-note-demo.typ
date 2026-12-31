#import "@cianel/core:0.1.0": doc, proof, marginnote

#show: doc.with(
  title: "Paper Note Demo: Attention Is All You Need",
  date: "2026-12-23",
  order: 2,
  tags: ("Docs/Demos", "Papers"),
  summary: "Live demonstration of Cianel's optional academic citation header, MathML, margin notes, derivation proof, and backlinks.",
  authors: ("Vaswani et al.",),
  venue: "NeurIPS",
  year: 2017,
  arxiv: "1706.03762",
  tldr: "Replaces recurrence and convolution with scaled dot-product self-attention.",
  pdf: true,
)

_English · #link("/zh/slides/paper-note-demo/")[阅读简体中文版本 →]_

This sample page triggers Cianel's optional academic citation line automatically simply because `authors`, `venue`, `year`, `arxiv`, and `tldr` were passed to `doc.with(...)`. Ordinary essays leave those fields unset and stay completely minimal.

== Scaled Dot-Product Attention

$ "Attention"(Q, K, V) = "softmax"((Q K^T) / sqrt(d_k)) V $

Scaling by $1 \/ sqrt(d_k)$ keeps softmax logits away from saturating regions as the embedding width $d_k$ grows.#footnote[When entries of $q$ and $k$ are independent with mean $0$ and variance $1$, their dot product $q dot k = sum_(i=1)^(d_k) q_i k_i$ has variance $d_k$.]#marginnote[Notice how this page also displays a *Linked from* backlink from the Writing Guide below.]

#proof(title: "Why divide by √d_k?")[
  For large $d_k$, unscaled dot products grow in magnitude like $sqrt(d_k)$. Softmax pushes large positive logits toward probability $1$, yielding tiny gradients everywhere else. Dividing by $sqrt(d_k)$ restores unit variance before exponentiation.
]

See the #link("/docs/guide/02-writing-and-typst/")[Writing & Typst Showcase] for the complete list of supported `doc.with(...)` parameters.
