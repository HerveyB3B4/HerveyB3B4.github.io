#import "@cianel/core:0.1.0": doc, callout

#show: doc.with(
  title: "site.toml 全量配置参考",
  date: "2026-12-28",
  order: 3,
  tags: ("中文/指南", "配置"),
  summary: "逐项说明 site.toml 所有有效配置键、自动 RSS/Atom/Sitemap 域名解析优先级与 Giscus 评论配置。",
)
#set text(lang: "zh")

_简体中文 · #link("/docs/guide/03-configuration/")[Read in English →]_

Cianel 所有配置都集中在站点根目录的 **`site.toml`** 中，无任何死配置键：以下每一项都直接对应 `src/cianel/config.py`、插件或模板中的真实逻辑。

== 1. `[site]` —— 站点身份与品牌

#table(
  columns: (auto, auto, auto, 1fr),
  table.header([键名], [类型], [默认值], [说明]),
  [`title`], [string], [`"Cianel"`], [页眉标题、`<title>` 与 RSS/Atom 标题],
  [`author`], [string], [`"Author"`], [页脚、Atom 与版权声明默认作者],
  [`description`], [string], [默认描述], [Meta description 与 RSS 频道描述],
  [`url`], [string], [`"auto"`], [规范域名（详见下方自动识别顺序）],
  [`base_path`], [string], [`""`], [可选子路径前缀（如 `"/notes"`）；`cianel dev` 中强制为 `""`],
  [`lang`], [string], [`"en"`], [`<html lang="...">` 与 RSS `<language>`],
  [`favicon`], [string], [`""`], [覆盖默认明暗自适应 `/assets/favicon.svg`],
  [`logo`], [string], [`""`], [自定义头像/Logo 图片路径或 URL，留空则显示默认 3D 几何 SVG 图标],
  [`handle`], [string], [`""`], [可选用户 ID 徽标，显示在站点标题旁（如 `"@zhw31"`）],
)

== 2. `[profile]`、`[home]`、`[[nav]]` 与 `[footer]`

- `[profile]`：`headline`、`bio`、`[[profile.links]]`（`label`、`icon`：`github | scholar | cv | mail | rss`、`href`）及 `[[profile.projects]]`（`name`、`href`、`desc`）。
- `[home]`：`recent_limit`（`8`）、`top_tags_limit`（`10`）、`recent_heading`、`projects_heading`。
- `[[nav]]`：顶部导航数组 `{ label, href }`（`footer.show_nav = true` 时同步镜像至页脚）。
- `[footer]`：`show_nav`（`true`）、`show_rss`（`true`）、`show_powered_by`（`true`）、`extra_text`（`""`）。

== 3. `[license]` —— 版权声明

#table(
  columns: (auto, auto, 1fr),
  table.header([键名], [默认值], [说明]),
  [`enabled`], [`true`], [全局开关（控制文末版权框与页脚许可链接）],
  [`name`], [`"CC BY-NC-SA 4.0"`], [许可名称（本模板默认为 `"MIT"`）],
  [`url`], [CC BY-NC-SA 链接], [许可协议超链接],
  [`author`], [`""`], [非空时覆盖 `site.author`],
  [`notice`], [默认文案], [文案中的 `{license}` 会替换为带链接的协议名],
  [`show_permalink`], [`true`], [是否显示一键复制规范永久链接按钮],
)

单篇文章可在 `doc.with(...)` 中传 `license: false`、`license: "MIT"` 或字典（`name`、`url`、`author`、`notice`）覆盖。

== 4. `[feeds]` —— 自动 RSS、Atom、Sitemap 与 `robots.txt`

#table(
  columns: (auto, auto, 1fr),
  table.header([键名], [默认值], [说明]),
  [`enabled`], [`true`], [所有订阅源与 SEO 产物总开关],
  [`rss` / `rss_path`], [`true` / `"rss.xml"`], [标准 RSS 2.0（含 `xmlns:atom`、`rel="self"`、`pubDate`、`<category>`、`isPermaLink="true"`）],
  [`atom` / `atom_path`], [`true` / `"atom.xml"`], [标准 Atom 1.0（含 `rel="self"`、`<author>`、`<category>`）],
  [`sitemap`], [`true`], [生成 `sitemap.xml`],
  [`robots`], [`true`], [生成 `robots.txt`（开启 `sitemap` 时自动附带 `Sitemap:`）],
  [`limit`], [`30`], [RSS/Atom 最大条数（`0` 表示不限量）],
  [`full_content`], [`false`], [设为 `true` 时在 `<content:encoded>` / `<content type="html">` 内嵌完整正文 HTML],
  [`include_types`], [`[]`], [限定包含的内容类型（留空表示所有允许进订阅源的类型）],
  [`exclude_tags`], [`[]`], [排除指定标签（大小写不敏感）],
  [`exclude_paths`], [`[]`], [排除匹配 glob 的路径（相对于 `content/`）],
)

订阅源摘要自动按 `summary` → `tldr` → 缓存正文纯文本摘要（`plain_excerpt`）回退。

=== 自动域名解析优先级

保持 `[site].url = "auto"` 时，`resolve_site_url()` 按以下顺序确定规范 URL：

1. 命令行 `cianel build --site-url https://...` 或环境变量 `CIANEL_SITE_URL`
2. 显式配置的非占位 `site.url`（非 `""`、`"auto"`、`https://example.com` 或 `https://example.github.io`）
3. `CNAME` 文件第一行（检查 `<root>/CNAME` 与 `<content_dir>/CNAME`）→ `https://<domain>`
4. GitHub Actions 环境变量 `GITHUB_REPOSITORY`：`owner/owner.github.io` → `https://owner.github.io`，`owner/repo` → `https://owner.github.io/repo`
5. 回退值：`https://example.com`

运行 `uv run cianel doctor` 可直接查看当前解析到的 `site_url` 与订阅源开关。

== 5. `[theme]` —— 主题、配置文件字体与行内覆写

#table(
  columns: (auto, auto, 1fr),
  table.header([键名], [默认值], [说明]),
  [`name`], [`"qianmo"`], [内置 `"qianmo"` 或 `"cactus"`，或本地 `./themes/<name>/`],
  [`color_mode`], [`"auto"`], [`"auto"`（跟随系统） \| `"light"` \| `"dark"`],
  [`prose_font`], [`"sans"`], [`"sans"` \| `"serif"` \| `"mono"`（无页面内手动切换条）],
  [`margin_notes`], [`true`], [宽屏启用 Tufted 右侧边注与图注/表注],
  [`override_css`], [`"themes/override/override.css"`], [Level 1b CSS 覆写文件],
  [`override_templates`], [`"themes/override/templates"`], [Level 2 Jinja2 模板覆写目录],
)

以下子表会自动生成 `<style id="cianel-config-theme">` 注入页面：
- `[theme.fonts]`：`webfont_css`，可选 `ui`、`prose`、`mono`、`sans`、`serif`、`math`。
- `[theme.colors.light]` 与 `[theme.colors.dark]`：`bg`、`text`、`muted`、`link`、`accent`、`accent_2`、`quote`。
- `[theme.layout]`：`stage_width`（别名 `content_max_width`）、`rail_width`（别名 `margin_width`）、`rail_gap`（别名 `margin_gap`）、`prose_line_height`。

#callout(title: "字体仅由配置控制", type: "tip")[
  所有字体栈统一收敛在 `site.toml` 中，读者端不提供手动字体切换按钮，确保页面排版一致且零闪屏。
]

== 6. `[build]`、`[dev]`、`[publish]` 与 `[typst]`

- *`[build]`*：`content_dir`（`"content"`）、`out_dir`（`"_site"`）、`cache_dir`（`".cianel-cache"`）、`compiler_mode`（`"parallel"` | `"auto"` | `"bundle"`）、`bundle_threshold`（`32`）、`bundle_batch_size`（`24`）、`jobs`（`0` = CPU 核数）、`clean`（`false`）、`with_drafts`（`false`）、`pdf`（`false` —— 网页端 `↓ PDF` 下载按钮全局默认值）。
- *`[dev]`*：`host`（`"127.0.0.1"`）、`port`（`4173`，占用时自动递增）、`open_browser`（`false`）、`with_search`（`false`）。
- *`[publish]`*：`default_publish`（`true` = 黑名单）、`local_only`（`["_wip/**", "**/local/**", "**/private/**"]` —— 仅 `dev` / `--local` 可见并标 `[LOCAL]`，生产构建排除）、`include`（`[]`）、`exclude`（`[]` —— 底层扫描忽略）、`ignore_file`（`".cianelignore"`）。
- *`[typst]`*：`binary`（`"typst"`）、`use_system_fonts`（默认 `false`；本模板开启 `true` 以支持内联 SVG 与 PDF 中文渲染）、`font_paths`（`[]`）、`features`（`["html"]`）、`extra_inputs`（`{}`）及 `[[typst.local_packages]]`（`namespace`、`name`、`version`、`git`、`ref`）。

== 7. `[types.<name>]` 与 `[plugins.*]`

无需写 Python 代码，直接声明 `[types.digest]`（`extensions`、`template`、`mode`、`emit_cover`、`index_in_archive`、`index_in_tags`、`index_in_search`、`index_in_feeds`）即可新增内容类型。

内置插件配置段：`[plugins.docs]`（`auto_tree = true`）、`[plugins.slides]`（`mode = "touying_html"`、`emit_cover = false`、`cover_ppi = 144`）、`[plugins.archive]`、`[plugins.tags]`（`separator = "/"`、`min_count = 1`、`related_count = 5`）、`[plugins.search]`（`engine = "auto"`）、`[plugins.backlinks]` 与 `[plugins.comments]`（Giscus）。

=== 开启 Giscus 评论

1. 在仓库开启 GitHub Discussions 并安装 #link("https://github.com/apps/giscus")[Giscus 应用]。
2. 在 #link("https://giscus.app/")[giscus.app] 复制 `repo`、`repo_id`、`category`、`category_id`。
3. 填入 `[plugins.comments]` 并将 `enabled` 设为 `true`。
4. 单篇文章设置 `comments: false` 即可单独关闭评论。

上一章：#link("/zh/guide/02-writing-and-typst/")[← 写作指南与元素实测] · 下一章：#link("/zh/customization/01-theming-and-layout/")[主题定制与对称布局 →]
