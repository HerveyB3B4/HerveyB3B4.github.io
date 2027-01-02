/* qianmo (浅墨) HCI & alphaXiv / ScholarPhi Interactive Layer */
(() => {
  const root = document.documentElement;
  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const safeDecode = (s) => {
    try { return decodeURIComponent(s); } catch { return s; }
  };

  // 1. Reading progress bar (rAF-throttled GPU scaleX)
  const progressEl = document.getElementById("qm-progress");
  if (progressEl && document.querySelector(".tl-prose")) {
    let pending = false;
    const updateProgress = () => {
      pending = false;
      const scrollable = document.documentElement.scrollHeight - window.innerHeight;
      const ratio = scrollable > 0 ? Math.min(1, Math.max(0, window.scrollY / scrollable)) : 0;
      progressEl.style.transform = `scaleX(${ratio.toFixed(4)})`;
    };
    const onScroll = () => {
      if (!pending) {
        pending = true;
        requestAnimationFrame(updateProgress);
      }
    };
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll, { passive: true });
    updateProgress();
  }

  // 2. Focus / Zen reading mode (`Z` shortcut or meta-line button)
  const focusBtn = document.getElementById("qm-focus-toggle");
  const setFocus = (on) => {
    root.classList.toggle("qm-focus", on);
    if (focusBtn) {
      focusBtn.setAttribute("aria-pressed", String(on));
      focusBtn.textContent = on ? "Exit focus (Z)" : "Focus";
    }
  };
  if (focusBtn) {
    focusBtn.addEventListener("click", () => setFocus(!root.classList.contains("qm-focus")));
    document.addEventListener("keydown", (e) => {
      if (e.defaultPrevented || e.isComposing || e.altKey || e.ctrlKey || e.metaKey || e.repeat) return;
      if (document.fullscreenElement) return;
      if (document.getElementById("tl-search-mask")?.classList.contains("is-open")) return;
      if (e.target.isContentEditable || e.target.closest("input, textarea, select, [role=textbox]")) return;
      if (e.key.toLowerCase() === "z") setFocus(!root.classList.contains("qm-focus"));
    });
  }

  // 3. ScholarPhi / alphaXiv contextual reference preview popover
  const popover = document.getElementById("qm-popover");
  if (popover) {
    const hidePopover = () => { popover.hidden = true; popover.innerHTML = ""; };
    const positionPopover = (anchor) => {
      const rect = anchor.getBoundingClientRect();
      const pw = popover.offsetWidth || 320;
      const ph = popover.offsetHeight || 90;
      const left = Math.min(Math.max(12, rect.left), window.innerWidth - pw - 12);
      let top = rect.bottom + 8;
      if (top + ph > window.innerHeight - 12) top = Math.max(12, rect.top - ph - 8);
      popover.style.left = `${left}px`;
      popover.style.top = `${top}px`;
    };
    const showPreview = (link) => {
      const href = link.getAttribute("href") || "";
      if (!href.startsWith("#")) return;
      const id = safeDecode(href.slice(1));
      const target = document.getElementById(id);
      if (!target) return;

      let label = "Reference";
      let snippet = "";
      if (link.getAttribute("role") === "doc-biblioref" || target.closest('[role="doc-bibliography"]')) {
        label = "Citation";
        const clone = target.cloneNode(true);
        clone.querySelectorAll("script, style, [role='doc-backlink']").forEach((n) => n.remove());
        snippet = clone.innerHTML.trim();
      } else if (target.tagName === "FIGURE") {
        const cap = target.querySelector("figcaption");
        label = cap ? cap.textContent.split(/[:·.]/)[0].trim() : "Figure";
        const clone = target.cloneNode(true);
        clone.querySelectorAll("script, style").forEach((n) => n.remove());
        snippet = clone.innerHTML.trim();
      } else if (target.tagName === "MATH" || target.querySelector("math")) {
        label = "Equation";
        const mathEl = target.tagName === "MATH" ? target : target.querySelector("math");
        snippet = mathEl ? mathEl.outerHTML : target.textContent.trim();
      } else {
        label = link.textContent.trim() || "Section";
        snippet = target.textContent.trim().slice(0, 220);
      }
      if (!snippet) return;

      const labelEl = document.createElement("div");
      labelEl.className = "qm-popover-label";
      labelEl.textContent = label;
      const bodyEl = document.createElement("div");
      bodyEl.innerHTML = snippet;
      bodyEl.querySelectorAll("script, iframe, object, embed, form").forEach((n) => n.remove());
      bodyEl.querySelectorAll("*").forEach((el) => {
        [...el.attributes].forEach((attr) => {
          const name = attr.name.toLowerCase();
          if (name.startsWith("on")) {
            el.removeAttribute(attr.name);
          } else if ((name === "href" || name === "src") && attr.value.trim().toLowerCase().startsWith("javascript:")) {
            el.removeAttribute(attr.name);
          }
        });
      });

      popover.innerHTML = "";
      popover.appendChild(labelEl);
      popover.appendChild(bodyEl);
      popover.hidden = false;
      positionPopover(link);
    };

    document.querySelectorAll('.tl-prose a[role="doc-biblioref"], .tl-prose a[href^="#loc-"]').forEach((link) => {
      if (link.closest('sup[role="doc-noteref"], sup[role="doc-backlink"]')) return;
      link.addEventListener("mouseenter", () => showPreview(link));
      link.addEventListener("focus", () => showPreview(link));
      link.addEventListener("mouseleave", hidePopover);
      link.addEventListener("blur", hidePopover);
    });
    window.addEventListener("scroll", hidePopover, { passive: true });
    document.addEventListener("keydown", (e) => { if (e.key === "Escape") hidePopover(); });
  }

  // 4. Code block copy buttons
  document.querySelectorAll(".tl-prose pre").forEach((pre) => {
    if (pre.parentElement?.classList.contains("qm-pre-wrap")) return;
    const wrap = document.createElement("div");
    wrap.className = "qm-pre-wrap";
    pre.parentNode.insertBefore(wrap, pre);
    wrap.appendChild(pre);

    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "qm-code-copy";
    btn.textContent = "Copy";
    btn.setAttribute("aria-label", "Copy code block");
    let timer;
    btn.addEventListener("click", async () => {
      const code = pre.querySelector("code")?.textContent ?? pre.textContent ?? "";
      try {
        await navigator.clipboard.writeText(code);
        btn.textContent = "Copied";
        btn.classList.add("is-copied");
      } catch {
        btn.textContent = "Press Ctrl+C";
      }
      clearTimeout(timer);
      timer = setTimeout(() => {
        btn.textContent = "Copy";
        btn.classList.remove("is-copied");
      }, 1400);
    });
    wrap.appendChild(btn);
  });

  // 5. Clickable heading `#` anchor copy
  document.querySelectorAll(".tl-prose h2[id], .tl-prose h3[id], .tl-prose h4[id]").forEach((heading) => {
    const id = heading.getAttribute("id");
    if (!id) return;
    heading.classList.add("has-anchor");
    const a = document.createElement("a");
    a.className = "qm-heading-anchor";
    a.href = `#${encodeURIComponent(id)}`;
    a.textContent = "#";
    a.setAttribute("aria-label", `Copy link to ${heading.textContent.trim()}`);
    let timer;
    a.addEventListener("click", async (e) => {
      e.preventDefault();
      const targetUrl = `${location.origin}${location.pathname}#${encodeURIComponent(id)}`;
      history.replaceState(null, "", `#${encodeURIComponent(id)}`);
      try {
        await navigator.clipboard.writeText(targetUrl);
        a.classList.add("is-copied");
        a.title = "Link copied";
      } catch {}
      clearTimeout(timer);
      timer = setTimeout(() => {
        a.classList.remove("is-copied");
        a.removeAttribute("title");
      }, 1200);
      if (!reducedMotion.matches) heading.scrollIntoView({ block: "start", behavior: "smooth" });
    });
    heading.insertBefore(a, heading.firstChild);
  });
})();
