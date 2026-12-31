# Local Typst Packages & WASM Plugins

Place project-local Typst packages here using the standard layout: `<namespace>/<name>/<version>/typst.toml`.
`cianel` mounts this directory at the highest priority inside the unified package stage (Windows NTFS Junction / POSIX symlink / copy fallback), with full support for native `#plugin("xxx.wasm")`.

按 Typst 官方目录规则存放项目级本地包，`cianel` 会以最高优先级自动挂载。
