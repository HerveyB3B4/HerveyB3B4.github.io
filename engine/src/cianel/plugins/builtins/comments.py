"""Built-in `comments` plugin (Giscus slot injection, disabled by default)."""

from __future__ import annotations

import html as html_lib
from typing import Any

from cianel.models import PageRecord, SlotInjection, VirtualPage
from cianel.plugins.protocol import SiteContext, CianelPlugin


class CommentsPlugin(CianelPlugin):
    name = "comments"
    priority = 90

    def inject_slots(self, ctx: SiteContext, page: PageRecord | VirtualPage) -> list[SlotInjection]:
        if isinstance(page, VirtualPage):
            return []
        if page.meta.get("comments") is False:
            return []
        repo = str(self.config.get("repo", "")).strip()
        repo_id = str(self.config.get("repo_id", "")).strip()
        category = str(self.config.get("category", "")).strip()
        category_id = str(self.config.get("category_id", "")).strip()
        if not (repo and repo_id and category and category_id):
            return []
        mapping = html_lib.escape(str(self.config.get("mapping", "pathname")))
        theme = html_lib.escape(str(self.config.get("theme", "preferred_color_scheme")))
        snippet = (
            '<section class="tl-comments" aria-label="Comments">\n'
            '  <script src="https://giscus.app/client.js"\n'
            f'    data-repo="{html_lib.escape(repo)}"\n'
            f'    data-repo-id="{html_lib.escape(repo_id)}"\n'
            f'    data-category="{html_lib.escape(category)}"\n'
            f'    data-category-id="{html_lib.escape(category_id)}"\n'
            f'    data-mapping="{mapping}"\n'
            '    data-reactions-enabled="1"\n'
            '    data-emit-metadata="0"\n'
            f'    data-theme="{theme}"\n'
            '    crossorigin="anonymous" async></script>\n'
            "</section>"
        )
        return [SlotInjection(slot="article_footer_start", html=snippet, priority=200)]


def create_plugin(config: dict[str, Any]) -> CianelPlugin:
    return CommentsPlugin()
