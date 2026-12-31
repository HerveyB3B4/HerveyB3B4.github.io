# Local Plugins

Drop single-file plugins (`my_plugin.py`) or folder plugins (`my_plugin/plugin.py`) here exporting `plugin` or `create_plugin(config)`. They are discovered and loaded automatically.
Plugins can register custom content types (`register_content_types`), mount bundled Typst/WASM packages (`register_typst_packages`), transform pages, generate virtual routes, or inject template slots.

在这里放置单文件或目录插件，导出 `plugin` 或 `create_plugin(config)` 即可自动加载。
