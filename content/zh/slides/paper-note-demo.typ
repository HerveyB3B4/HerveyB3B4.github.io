#import "@cianel/core:0.1.0": doc, proof, marginnote

#show: doc.with(
  title: "论文精读演示：Attention Is All You Need",
  date: "2026-12-23",
  order: 2,
  tags: ("中文/演示", "论文"),
  summary: "实时演示可选学术引文栏、原生 MathML 缩放点积公式、Tufted 边注、折叠推导与反向链接。",
  authors: ("Vaswani et al.",),
  venue: "NeurIPS",
  year: 2017,
  arxiv: "1706.03762",
  tldr: "以缩放点积自注意力机制取代循环与卷积网络。",
  pdf: true,
)
#set text(lang: "zh")

_简体中文 · #link("/docs/slides/paper-note-demo/")[Read in English →]_

只要在 `doc.with(...)` 中传入 `authors`、`venue`、`year`、`arxiv`、`tldr`，顶部就会自动渲染克制的学术引文栏；普通随笔不填这些字段时保持极简。

== 缩放点积注意力机制

$ "Attention"(Q, K, V) = "softmax"((Q K^T) / sqrt(d_k)) V $

随着维度 $d_k$ 增大，除以 $sqrt(d_k)$ 可避免 softmax 进入梯度饱和区。#footnote[当 $q$ 与 $k$ 的分量独立同分布且均值为 $0$、方差为 $1$ 时，点积 $q dot k = sum_(i=1)^(d_k) q_i k_i$ 的方差恰为 $d_k$。]#marginnote[本页底部还会自动展示来自《写作指南与元素实测》的 *Linked from* 反向链接。]

#proof(title: "为什么除以 √d_k？")[
  当 $d_k$ 较大时，未缩放的点积幅值会按 $sqrt(d_k)$ 增长，softmax 将概率集中到极大值附近导致其余位置梯度趋近于零。缩放后方差恢复为 $1$，训练更稳定。
]

全部 `doc.with(...)` 参数说明请见 #link("/zh/guide/02-writing-and-typst/")[写作指南与元素实测]。
