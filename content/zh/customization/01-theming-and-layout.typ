#import "@cianel/core:0.1.0": doc, callout

#show: doc.with(
  title: "主题定制与对称响应布局",
  date: "2026-12-27",
  order: 1,
  tags: ("中文/主题",),
  summary: "超宽屏三栏居中布局、多级手风琴侧栏、qianmo 与 cactus 声明式继承、3D 几何图标、OKLCH 预设与模板覆写。",
)
#set text(lang: "zh")

_简体中文 · #link("/docs/customization/01-theming-and-layout/")[Read in English →]_

Cianel 采用基于共享核心（`themes/_base/`）的*声明式主题继承*：

- *`qianmo`（浅墨，默认）* —— 面向技术与科研阅读的 HCI 主题，继承 `_base` 并叠加 APCA 校准暖宣纸明暗色板、阅读进度条、零偏移专注模式（`Z`）、ScholarPhi/alphaXiv 风格引用悬浮预览、代码块复制按钮与章节 `#` 锚点。
- *`cactus`* —— 经典极简备选主题，继承 `_base` 并保留原始 Astro Cactus 暖纸配色与紧凑间距。

== 1. 对称三栏居中响应布局

首页、归档、标签、独立 `page`、文章与幻灯片全部锁定同一条中心中轴线。无论是否包含右侧边注或左侧导航栏，正文列在水平方向上*零偏移*：

#table(
  columns: (auto, 1fr, 1fr),
  table.header([视口宽度], [几何结构], [导航与边注表现]),
  [`< 1140px`], [单列居中（`max-width: var(--stage-w)`）], [正文上方折叠手风琴菜单；脚注折叠为点击展开胶囊；图注/表注居中置于下方],
  [`>= 1140px`], [对称三栏网格（`--rail-w | --stage-w | --rail-w`），`clamp()` 流体适配 `2560px+` 超宽屏], [左侧吸顶手风琴（目录树 + 嵌套 `h2`–`h4` 大纲）；右侧专供脚注、`#marginnote` 与图表注],
)

*零偏移专注模式（`Z`）：* 通过 `opacity: 0; visibility: hidden; pointer-events: none` 淡出页眉装饰与左侧导航栏（绝不使用 `display: none`），正文列保持 `0.00px` 零位移。

== 2. 多级合并手风琴与快捷键

`nav_accordion.html` 将目录树与嵌套 `h2`–`h4` 标题大纲合二为一，统一置于 `<aside class="tl-rail-left">` 中。标题数超过 12 个的长文档会自动折叠非当前分支，由 ScrollSpy 跟随展开。点击 `<summary>` 内的标题链接会阻止事件冒泡，跳转时不会误折父级分组。

#table(
  columns: (auto, 1fr),
  table.header([快捷键], [功能]),
  [`Ctrl/Cmd + K`], [打开全局搜索弹窗],
  [`Z`], [切换零偏移专注（Zen）阅读模式],
  [`←` / `→` / `Space`], [切换幻灯片页面],
  [`Home` / `End`], [跳转至第一页 / 最后一页幻灯片],
  [`F`], [切换幻灯片全屏播放],
  [`Esc`], [关闭搜索框、引用浮窗或移动端菜单],
)

== 3. 3D 等距 SVG 图标与自定义头像 / ID

默认情况下，Cianel 使用纯代码绘制的 3D 等距几何 C 棱柱 + 分层纸页 + 悬浮朱砂印章方块（`partials/logo.html`），并配以明暗自适应的 `favicon.svg`。无需改 CSS，只需在 `site.toml` 中配置即可换成你自己的头像与用户 ID：

```toml
[site]
logo = "/assets/avatar.png"   # 替换默认 3D SVG 图标（留空则使用默认图标）
handle = "@zhw31"             # 在站点标题旁显示克制的等宽用户 ID 徽标
```

== 4. 三层无冲突定制方案

=== Level 1a：直接在 `site.toml` 行内覆写

无需创建任何 CSS 文件，直接修改 `[theme.colors.*]`、`[theme.fonts]` 与 `[theme.layout]`（自动注入 `<style id="cianel-config-theme">`）：

```toml
[theme.colors.light]
accent = "oklch(55.27% 0.195 19.06)"
link = "oklch(55.44% 0.0431 185.69)"

[theme.layout]
stage_width = "48rem"
rail_width = "16rem"
rail_gap = "2.25rem"
prose_line_height = "1.82"
```

=== Level 1b：可直接复制的 3 套 OKLCH 配色预设（`themes/override/override.css`）

*`qianmo` 暖宣纸与朱砂（默认内置）：*
```css
:root {
  --color-global-bg: oklch(97.3% 0.009 84);
  --color-global-text: oklch(22.5% 0.012 60);
  --color-muted: oklch(44.5% 0.014 64);
  --color-link: oklch(44% 0.135 27);
  --color-accent: oklch(47.5% 0.165 26);
  --color-accent-2: oklch(17% 0.012 55);
  --color-quote: oklch(41% 0.085 42);
}
html[data-theme="dark"] {
  --color-global-bg: oklch(19.2% 0.007 72);
  --color-global-text: oklch(89% 0.011 85);
  --color-muted: oklch(71% 0.013 80);
  --color-link: oklch(77% 0.115 58);
  --color-accent: oklch(77% 0.135 70);
  --color-accent-2: oklch(95.5% 0.009 85);
  --color-quote: oklch(83% 0.085 85);
}
```

*经典 Astro Cactus（绯红 / 薄荷）：*
```css
:root {
  --color-global-bg: oklch(98.48% 0 0);
  --color-global-text: oklch(26.99% 0.0096 235.05);
  --color-muted: oklch(44.6% 0.03 256.802);
  --color-link: oklch(55.44% 0.0431 185.69);
  --color-accent: oklch(55.27% 0.195 19.06);
  --color-accent-2: oklch(18.15% 0 0);
  --color-quote: oklch(55.27% 0.195 19.06);
}
html[data-theme="dark"] {
  --color-global-bg: oklch(23.64% 0.0045 248);
  --color-global-text: oklch(83.54% 0 264);
  --color-muted: oklch(70.7% 0.022 261.325);
  --color-link: oklch(70.44% 0.1133 349);
  --color-accent: oklch(70.91% 0.1415 163.7);
  --color-accent-2: oklch(94.66% 0 0);
  --color-quote: oklch(94.8% 0.106 136.49);
}
```

*青灰学术单色（Slate Ink）：*
```css
:root {
  --color-global-bg: oklch(97.8% 0.004 250);
  --color-global-text: oklch(22% 0.015 250);
  --color-muted: oklch(50% 0.015 250);
  --color-link: oklch(45% 0.12 245);
  --color-accent: oklch(42% 0.14 250);
  --color-accent-2: oklch(16% 0.015 250);
  --color-quote: oklch(45% 0.05 250);
}
html[data-theme="dark"] {
  --color-global-bg: oklch(18% 0.01 250);
  --color-global-text: oklch(89% 0.008 250);
  --color-muted: oklch(68% 0.012 250);
  --color-link: oklch(75% 0.11 235);
  --color-accent: oklch(76% 0.12 240);
  --color-accent-2: oklch(95% 0.006 250);
  --color-quote: oklch(78% 0.04 250);
}
```

=== Level 2：Jinja2 模板覆写与 8 个插件槽位

放入 `themes/override/templates/` 的同名文件会自动覆盖当前主题与 `_base`。常用过滤器：`| tag_slug`、`| toc_tree`、`| url`（子路径前缀）。全部 8 个注入槽位：`head_end`、`body_start`、`navbar_end`、`article_header_end`、`article_footer_start`、`sidebar_right_end`、`footer_end`、`body_end`。

=== Level 3：编写子主题或独立主题

在 `themes/<my-theme>/theme.toml` 中声明 `extends = "_base"`、`styles = [...]`、`scripts = [...]`，按需提供 CSS/JS 与钩子模板（`meta_actions.html`、`theme_chrome_top.html`、`theme_chrome_bottom.html`）。

#callout(title: "禁止在子主题中 extends base.html", type: "warn")[
  请勿在子主题的 `base.html` 中写 `{% extends "base.html" %}`，否则 Jinja2 `ChoiceLoader` 会陷入无限递归。请始终使用 `theme.toml` 声明式继承。
]

上一章：#link("/zh/guide/03-configuration/")[← 全量配置参考] · 下一章：#link("/zh/customization/02-plugins-and-ecosystem/")[插件系统与 Typst 包生态 →]
