#import "@cianel/core:0.1.0": doc, callout
#show: doc.with(
  title: "一生一芯 (YSYX) 学习记录",
  date: "2026-08-01",
  order: 0,
  tags: ("YSYX", "体系结构", "数字电路"),
  summary: "从晶体管搭出第一颗门电路，到实现 miniRV 处理器与完成 Verilog/C 预学习。",
)

#set text(lang: "zh")

这里汇总了「一生一芯（OneStudentOneChip）」预学习阶段的完整 Typst 笔记，按 *F 阶段（数字逻辑与处理器）* 与 *E 阶段（Verilog 与 C 语言）* 两个目录组织。

所有笔记保留原始的题目、逻辑推导、Logisim 电路图、RISC-V 指令编码表、HDLBits 状态转移图及 `src/` 参考源码，并通过 `@local/ysyx:0.1.0` 适配网页端原生 MathML/SVG 渲染与按需 PDF 下载。

#figure(
  table(
    columns: (auto, auto, 1fr, auto),
    align: (left, left, left, right),
    table.header([阶段], [模块], [主题], [记录日期]),
    [F 阶段], [F3], [#link("/courses/ysyx/f-stage/f3/")[数字逻辑电路基础]], [2026-08-25],
    [F 阶段], [F4], [#link("/courses/ysyx/f-stage/f4/")[计算机系统的状态机模型]], [2026-09-05],
    [F 阶段], [F5], [#link("/courses/ysyx/f-stage/f5/")[支持数列求和的简单处理器]], [2026-09-14],
    [F 阶段], [F6 (v2407)], [#link("/courses/ysyx/f-stage/f6-v2407/")[功能完备的迷你 RISC-V 处理器]], [2026-09-28],
    [F 阶段], [F6 (v2607)], [#link("/courses/ysyx/f-stage/f6-v2607/")[简易输入输出]], [2026-10-08],
    [E 阶段], [E1], [#link("/courses/ysyx/e-stage/e1/")[硬件描述语言 (Verilog / HDLBits)]], [2026-10-26],
    [E 阶段], [E2], [#link("/courses/ysyx/e-stage/e2/")[C 语言程序设计]], [2026-11-12],
  ),
  caption: [一生一芯预学习阶段各模块完成进度与目录索引。],
) <tbl:ysyx-roadmap>

#callout(title: "阅读提示", type: "tip")[
  网页端已为 Logisim 电路图和 Fletcher 状态机图添加了深色模式衬底保护，切换明暗主题均可清晰阅读。全站默认关闭 PDF 生成（`[build].pdf = false`）；如需为本课程目录或单篇笔记开启 `↓ PDF` 下载按钮，只需在 `_meta.toml` 写入 `pdf = true` 或在文档头加上 `pdf: true`。
]
