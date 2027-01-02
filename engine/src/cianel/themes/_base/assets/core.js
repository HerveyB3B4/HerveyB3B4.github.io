/* cianel `_base` client runtime: theme toggle, mobile nav, unified accordion + ScrollSpy,
 * Tufted sidenotes, copy permalink, live filters, SVG slide deck viewer, Ctrl+K search.
 */
(() => {
  const root = document.documentElement;
  const BASE = root.dataset.base || "";
  const safeDecode = (s) => {
    try { return decodeURIComponent(s); } catch { return s; }
  };
  const withBase = (p) => {
    const s = String(p || "");
    if (!BASE || !s.startsWith("/") || s.startsWith("//") || s === BASE || s.startsWith(BASE + "/")) return s;
    return BASE + s;
  };

  // Theme toggle (persisted to localStorage)
  const themeBtn = document.getElementById("tl-theme-toggle");
  if (themeBtn) {
    themeBtn.addEventListener("click", () => {
      const next = root.getAttribute("data-theme") === "dark" ? "light" : "dark";
      root.setAttribute("data-theme", next);
      try { localStorage.setItem("cianel-theme", next); } catch {}
    });
  }

  // Mobile hamburger navigation
  const header = document.getElementById("tl-header");
  const menuBtn = document.getElementById("tl-menu-toggle");
  if (header && menuBtn) {
    const setMenu = (open) => {
      header.classList.toggle("menu-open", open);
      menuBtn.setAttribute("aria-label", open ? "Close menu" : "Open menu");
      menuBtn.setAttribute("aria-expanded", String(open));
    };
    menuBtn.addEventListener("click", () => setMenu(!header.classList.contains("menu-open")));
    document.addEventListener("click", (event) => {
      if (!header.contains(event.target) || event.target.closest("a")) setMenu(false);
    });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && header.classList.contains("menu-open")) {
        setMenu(false);
        menuBtn.focus();
      }
    });
  }

  // Single responsive breakpoint matching core.css symmetric 3-track grid
  const mqWide = window.matchMedia("(min-width: 1140px)");
  const syncDrawers = () => {
    document.querySelectorAll(".tl-rail-left > details.tl-nav-drawer").forEach((d) => {
      if (mqWide.matches) d.setAttribute("open", "");
      else d.removeAttribute("open");
    });
  };
  syncDrawers();
  mqWide.addEventListener("change", syncDrawers);

  // Unified Accordion: clicking a link inside <summary> navigates without toggling parent <details>
  document.querySelectorAll(".tl-acc-summary > a.tl-acc-link").forEach((link) => {
    link.addEventListener("click", (event) => {
      event.stopPropagation();
      const href = link.getAttribute("href") || "";
      if (href.startsWith("#")) {
        const group = link.closest("details.tl-acc-group");
        if (group) {
          group.open = true;
          group.dataset.userToggled = "1";
        }
        if (!mqWide.matches) {
          const drawer = link.closest("details.tl-nav-drawer");
          if (drawer) drawer.open = false;
        }
      }
    });
  });
  document.querySelectorAll(".tl-acc-summary").forEach((summary) => {
    summary.addEventListener("click", () => {
      const group = summary.parentElement;
      if (group && group.tagName === "DETAILS") group.dataset.userToggled = "1";
    });
  });

  // ScrollSpy for unified accordion TOC (disabled when the SVG deck controller owns #slide-N links).
  // Dense docs (> 12 headings) set data-toc-auto="true" to collapse inactive branches while scrolling.
  const railLeft = document.querySelector(".tl-rail-left");
  const autoCollapse = railLeft?.dataset.tocAuto === "true";
  const hasDeck = !!document.querySelector("[data-slide-deck]");
  const tocLinks = hasDeck ? [] : [...document.querySelectorAll('.tl-acc-toc a[href^="#"]')];
  const tocGroups = [...document.querySelectorAll("details.tl-acc-group[data-toc-group]")];
  const tocTargets = tocLinks
    .map((link) => {
      const id = safeDecode(link.getAttribute("href").slice(1));
      const el = document.getElementById(id);
      return el ? { link, el } : null;
    })
    .filter(Boolean);

  const ensureVisibleInAside = (el) => {
    if (!railLeft || railLeft.scrollHeight <= railLeft.clientHeight) return;
    const asideRect = railLeft.getBoundingClientRect();
    const elRect = el.getBoundingClientRect();
    if (elRect.top < asideRect.top + 16) {
      railLeft.scrollTop -= asideRect.top + 16 - elRect.top;
    } else if (elRect.bottom > asideRect.bottom - 16) {
      railLeft.scrollTop += elRect.bottom - (asideRect.bottom - 16);
    }
  };

  const activeDocLink = document.querySelector('.tl-acc-root a[aria-current="page"]');
  if (activeDocLink) ensureVisibleInAside(activeDocLink);

  if (tocTargets.length) {
    let lastActive = null;
    let rafPending = false;
    const syncTocAccordion = (activeLink) => {
      const keepOpen = new Set();
      let node = activeLink.closest("details.tl-acc-group[data-toc-group]");
      while (node) {
        keepOpen.add(node);
        node = node.parentElement?.closest("details.tl-acc-group[data-toc-group]");
      }
      if (autoCollapse) {
        for (const grp of tocGroups) {
          if (keepOpen.has(grp)) grp.open = true;
          else if (!grp.dataset.userToggled) grp.open = false;
        }
      } else {
        for (const grp of keepOpen) grp.open = true;
      }
    };
    const updateScrollSpy = () => {
      rafPending = false;
      const atBottom = window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 24;
      let chosen = tocTargets[0];
      if (atBottom) {
        chosen = tocTargets[tocTargets.length - 1];
      } else {
        for (const item of tocTargets) {
          if (item.el.getBoundingClientRect().top <= 110) chosen = item;
          else break;
        }
      }
      if (chosen.link === lastActive) return;
      if (lastActive) {
        lastActive.classList.remove("is-active");
        lastActive.removeAttribute("aria-current");
      }
      chosen.link.classList.add("is-active");
      chosen.link.setAttribute("aria-current", "location");
      lastActive = chosen.link;
      syncTocAccordion(chosen.link);
      ensureVisibleInAside(chosen.link);
    };
    const scheduleSpy = () => {
      if (!rafPending) {
        rafPending = true;
        requestAnimationFrame(updateScrollSpy);
      }
    };
    window.addEventListener("scroll", scheduleSpy, { passive: true });
    window.addEventListener("resize", scheduleSpy, { passive: true });
    updateScrollSpy();
  }

  // Back-to-top button
  const topBtn = document.getElementById("tl-back-to-top");
  if (topBtn) {
    const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
    const syncTopBtn = () => {
      const show = window.scrollY > 420;
      if (show) {
        topBtn.hidden = false;
        topBtn.classList.add("is-visible");
      } else {
        topBtn.classList.remove("is-visible");
        topBtn.hidden = true;
      }
    };
    window.addEventListener("scroll", syncTopBtn, { passive: true });
    syncTopBtn();
    topBtn.addEventListener("click", () => {
      window.scrollTo({ top: 0, behavior: reducedMotion.matches ? "auto" : "smooth" });
    });
  }

  // Tufted sidenotes: pulse on wide desktop margin, toggle inline on compact screens
  const noteEntries = [];
  const collapseAllNotes = (except) => {
    noteEntries.forEach(({ link, note }) => {
      if (note === except) return;
      note.classList.remove("is-expanded");
      link.classList.remove("is-expanded");
      link.setAttribute("aria-expanded", "false");
    });
  };
  document.querySelectorAll(".tl-doc-layout.has-margin-notes sup[data-sidenote] > a").forEach((link) => {
    const noteId = link.parentElement?.getAttribute("data-sidenote");
    if (!noteId) return;
    const note = document.getElementById(noteId);
    if (!note) return;
    link.setAttribute("aria-controls", noteId);
    link.setAttribute("aria-expanded", "false");
    noteEntries.push({ link, note });

    let pulseTimer;
    link.addEventListener("click", (event) => {
      const floating = getComputedStyle(note).float === "right";
      event.preventDefault();
      if (floating) {
        note.classList.remove("is-pulse");
        void note.offsetWidth;
        note.classList.add("is-pulse");
        clearTimeout(pulseTimer);
        pulseTimer = setTimeout(() => note.classList.remove("is-pulse"), 1200);
        return;
      }
      const willOpen = !note.classList.contains("is-expanded");
      collapseAllNotes(willOpen ? note : null);
      note.classList.toggle("is-expanded", willOpen);
      link.classList.toggle("is-expanded", willOpen);
      link.setAttribute("aria-expanded", String(willOpen));
    });
  });
  mqWide.addEventListener("change", () => {
    noteEntries.forEach(({ link, note }) => {
      if (getComputedStyle(note).float === "right") {
        note.classList.remove("is-expanded");
        link.classList.remove("is-expanded");
        link.setAttribute("aria-expanded", "false");
      }
    });
  });

  // Copy permalink button inside license notice
  document.querySelectorAll("[data-copy-text]").forEach((btn) => {
    const label = btn.textContent;
    let timer;
    btn.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(btn.dataset.copyText);
        btn.textContent = "Link copied";
      } catch {
        btn.textContent = label;
        window.getSelection()?.selectAllChildren(btn);
      }
      clearTimeout(timer);
      timer = setTimeout(() => { btn.textContent = label; }, 1400);
    });
  });

  // Archive live filter
  const arcInput = document.getElementById("tl-archive-filter");
  if (arcInput) {
    arcInput.addEventListener("input", () => {
      const q = arcInput.value.trim().toLowerCase();
      document.querySelectorAll("[data-archive-group]").forEach((grp) => {
        let visible = 0;
        grp.querySelectorAll("[data-archive-item]").forEach((row) => {
          const hay = (row.getAttribute("data-hay") || "").toLowerCase();
          const show = !q || hay.includes(q);
          row.style.display = show ? "" : "none";
          if (show) visible += 1;
        });
        grp.style.display = visible > 0 ? "" : "none";
      });
    });
  }

  // Tags multi-tag AND/OR filter
  const tagChips = document.querySelectorAll("[data-tag-chip]");
  const tagDocs = document.querySelectorAll("[data-tag-doc]");
  const tagModeBtn = document.getElementById("tl-tag-mode");
  if (tagChips.length && tagDocs.length) {
    const selected = new Set();
    let mode = "and";
    const applyTagFilter = () => {
      tagDocs.forEach((doc) => {
        if (selected.size === 0) {
          doc.style.display = "";
          return;
        }
        const docTags = new Set((doc.getAttribute("data-doc-tags") || "").split("|").filter(Boolean));
        const ok = mode === "and"
          ? [...selected].every((t) => docTags.has(t))
          : [...selected].some((t) => docTags.has(t));
        doc.style.display = ok ? "" : "none";
      });
    };
    tagChips.forEach((chip) => {
      chip.addEventListener("click", () => {
        const tag = chip.getAttribute("data-tag-chip");
        if (selected.has(tag)) selected.delete(tag);
        else selected.add(tag);
        chip.setAttribute("aria-pressed", String(selected.has(tag)));
        applyTagFilter();
      });
    });
    if (tagModeBtn) {
      tagModeBtn.addEventListener("click", () => {
        mode = mode === "and" ? "or" : "and";
        tagModeBtn.textContent = mode === "and" ? "Match all (AND)" : "Match any (OR)";
        applyTagFilter();
      });
    }
  }

  // SVG slide deck viewer: parses escaped `data-slides` JSON, syncs `#slide-N` hash + left accordion,
  // updates the stage progress bar, and preloads the next slide SVG for instant stepping.
  const mask = document.getElementById("tl-search-mask");
  const slideNavLinks = [...document.querySelectorAll('.tl-acc-toc a[href^="#slide-"]')];
  document.querySelectorAll("[data-slide-deck]").forEach((deck, index) => {
    let slides;
    try { slides = JSON.parse(deck.dataset.slides); } catch { return; }
    if (!Array.isArray(slides) || !slides.length) return;
    const img = deck.querySelector("[data-deck-img]");
    const counter = deck.querySelector("[data-deck-counter]");
    const bar = deck.querySelector("[data-deck-bar]");
    const prev = deck.querySelector("[data-deck-prev]");
    const next = deck.querySelector("[data-deck-next]");
    const full = deck.querySelector("[data-deck-full]");
    let page = 0;

    const syncOutline = (pos) => {
      if (index !== 0 || !slideNavLinks.length) return;
      slideNavLinks.forEach((link, idx) => {
        const active = idx === pos;
        link.classList.toggle("is-active", active);
        if (active) {
          link.setAttribute("aria-current", "location");
          ensureVisibleInAside(link);
        } else {
          link.removeAttribute("aria-current");
        }
      });
    };

    const show = (position, syncHash = false) => {
      page = Math.max(0, Math.min(slides.length - 1, position));
      img.src = slides[page];
      img.alt = `${deck.getAttribute("aria-label")} · Slide ${page + 1}`;
      counter.textContent = `${page + 1} / ${slides.length}`;
      if (bar) bar.style.width = `${((page + 1) / slides.length) * 100}%`;
      prev.setAttribute("aria-disabled", String(page === 0));
      next.setAttribute("aria-disabled", String(page === slides.length - 1));
      syncOutline(page);
      if (page + 1 < slides.length) {
        const preload = new Image();
        preload.src = slides[page + 1];
      }
      if (syncHash && index === 0) {
        history.replaceState(null, "", `#slide-${page + 1}`);
      }
    };

    const parseHashSlide = () => {
      const m = /^#slide-(\d+)$/.exec(location.hash);
      return m ? Number(m[1]) - 1 : 0;
    };

    show(index === 0 ? parseHashSlide() : 0, false);
    prev.addEventListener("click", () => show(page - 1, true));
    next.addEventListener("click", () => show(page + 1, true));

    if (index === 0) {
      slideNavLinks.forEach((link, idx) => {
        link.addEventListener("click", (e) => {
          e.preventDefault();
          show(idx, true);
          if (!mqWide.matches) {
            const drawer = link.closest("details.tl-nav-drawer");
            if (drawer) drawer.open = false;
          }
        });
      });
      window.addEventListener("hashchange", () => show(parseHashSlide(), false));
    }

    full.hidden = !document.fullscreenEnabled || !deck.requestFullscreen;
    const toggleFull = async () => {
      if (full.hidden) return;
      try {
        if (document.fullscreenElement === deck) await document.exitFullscreen();
        else await deck.requestFullscreen();
      } catch {}
    };
    full.addEventListener("click", toggleFull);
    document.addEventListener("fullscreenchange", () => {
      const active = document.fullscreenElement === deck;
      full.textContent = active ? "Exit fullscreen" : "Fullscreen";
      full.setAttribute("aria-pressed", String(active));
    });
    document.addEventListener("keydown", (e) => {
      if (e.defaultPrevented || e.isComposing || e.altKey || e.ctrlKey || e.metaKey ||
          mask?.classList.contains("is-open") || e.target.isContentEditable ||
          e.target.closest("input, textarea, select, [role=textbox]")) return;
      if (!deck.contains(e.target) && !(e.target === document.body &&
          (document.fullscreenElement ? document.fullscreenElement === deck : index === 0))) return;
      if (e.key === " " && e.target.closest("button")) return;
      if (e.key === "ArrowLeft") show(page - 1, true);
      else if (e.key === "ArrowRight" || e.key === " ") show(page + 1, true);
      else if (e.key === "Home") show(0, true);
      else if (e.key === "End") show(slides.length - 1, true);
      else if (e.key.toLowerCase() === "f" && !e.repeat) toggleFull();
      else return;
      e.preventDefault();
    });
  });

  // Ctrl+K Global Search (Pagefind if available -> /search-index.json fallback)
  const input = document.getElementById("tl-search-input");
  const resultsEl = document.getElementById("tl-search-results");
  const openBtn = document.getElementById("tl-search-open");
  const closeBtn = document.getElementById("tl-search-close");
  if (mask && input && resultsEl) {
    let indexData = null;
    let pagefindMod = null;
    let checkedPagefind = false;

    const escapeHtml = (s) => String(s)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&#39;");

    const ensureSearchBackend = async () => {
      if (!checkedPagefind) {
        checkedPagefind = true;
        try {
          pagefindMod = await import(`${BASE}/pagefind/pagefind.js`);
          await pagefindMod.init();
        } catch {
          pagefindMod = null;
        }
      }
      if (!pagefindMod && !indexData) {
        try {
          const resp = await fetch(`${BASE}/search-index.json`);
          if (resp.ok) indexData = await resp.json();
        } catch {
          indexData = [];
        }
      }
    };

    const renderHits = (items, emptyMsg = "No results found.") => {
      if (!items.length) {
        resultsEl.innerHTML = `<div style="padding:0.75rem 0;color:var(--color-muted);font-size:0.82rem;">${escapeHtml(emptyMsg)}</div>`;
        return;
      }
      resultsEl.innerHTML = items.map((item) => (
        `<a class="tl-sr-item" href="${escapeHtml(withBase(item.href))}">` +
        `<span class="tl-sr-title">${escapeHtml(item.title)}</span>` +
        `<span class="tl-sr-meta">${escapeHtml(item.meta)}</span></a>`
      )).join("");
    };

    const runSearch = async () => {
      const q = input.value.trim();
      await ensureSearchBackend();
      if (pagefindMod && q) {
        const res = await pagefindMod.search(q);
        const top = await Promise.all(res.results.slice(0, 12).map((r) => r.data()));
        renderHits(top.map((item) => ({
          href: item.url,
          title: item.meta?.title || item.url,
          meta: "Pagefind",
        })));
        return;
      }

      const needle = q.toLowerCase();
      const hits = (indexData || []).filter((item) => {
        if (!needle) return true;
        const tagBlob = (item.tags || []).map((t) => "#" + t).join(" ");
        return `${item.title} ${item.summary} ${item.text} ${tagBlob}`.toLowerCase().includes(needle);
      }).slice(0, 15);

      renderHits(hits.map((item) => ({
        href: item.route,
        title: item.title,
        meta: item.date || item.type,
      })));
    };

    let priorFocus;
    const openSearch = async () => {
      if (document.fullscreenElement) await document.exitFullscreen();
      priorFocus = document.activeElement;
      mask.classList.add("is-open");
      runSearch();
      setTimeout(() => input.focus(), 15);
    };
    const closeSearch = () => {
      if (!mask.classList.contains("is-open")) return;
      mask.classList.remove("is-open");
      priorFocus?.focus();
    };

    if (openBtn) openBtn.addEventListener("click", openSearch);
    if (closeBtn) closeBtn.addEventListener("click", closeSearch);
    mask.addEventListener("click", (e) => { if (e.target === mask) closeSearch(); });
    input.addEventListener("input", runSearch);

    document.addEventListener("keydown", (e) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        if (mask.classList.contains("is-open")) closeSearch();
        else openSearch();
      } else if (e.key === "Escape") {
        closeSearch();
      }
    });
  }
})();
