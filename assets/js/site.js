// Theme toggle, copy buttons, table-of-contents highlighting, reveal-on-scroll.
// The page works without it; this only adds conveniences.
(function () {
  const root = document.documentElement;
  root.classList.remove("no-js");

  // ---- theme ----
  const toggle = document.querySelector(".theme-toggle");
  if (toggle) {
    toggle.addEventListener("click", () => {
      const next = root.dataset.theme === "dark" ? "light" : "dark";
      root.dataset.theme = next;
      try { localStorage.setItem("theme", next); } catch (e) {}
    });
  }
  const mq = window.matchMedia("(prefers-color-scheme: dark)");
  mq.addEventListener("change", (e) => {
    let saved = null;
    try { saved = localStorage.getItem("theme"); } catch (err) {}
    if (!saved) root.dataset.theme = e.matches ? "dark" : "light";
  });

  // ---- copy buttons on code blocks ----
  const copyIcon = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15V5a2 2 0 0 1 2-2h10"/></svg>';
  const okIcon = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12l5 5 9-10"/></svg>';
  document.querySelectorAll(".code").forEach((block) => {
    const pre = block.querySelector("pre");
    if (!pre || !navigator.clipboard) return;
    const btn = document.createElement("button");
    btn.className = "copy";
    btn.type = "button";
    btn.setAttribute("aria-label", "Copy to clipboard");
    btn.innerHTML = copyIcon;
    btn.addEventListener("click", async () => {
      // Copy commands only: drop prompts and comment-only lines.
      const clone = pre.cloneNode(true);
      clone.querySelectorAll(".prompt").forEach((n) => n.remove());
      const text = clone.textContent
        .split("\n")
        .filter((l) => !/^\s*#/.test(l))
        .join("\n")
        .trim();
      try {
        await navigator.clipboard.writeText(text);
        btn.innerHTML = okIcon;
        btn.classList.add("done");
        setTimeout(() => { btn.innerHTML = copyIcon; btn.classList.remove("done"); }, 1600);
      } catch (e) {}
    });
    block.appendChild(btn);
  });

  // ---- TOC scrollspy ----
  const tocLinks = [...document.querySelectorAll(".toc a[href^='#']")];
  if (tocLinks.length && "IntersectionObserver" in window) {
    const byId = new Map(tocLinks.map((a) => [decodeURIComponent(a.hash.slice(1)), a]));
    const targets = [...byId.keys()].map((id) => document.getElementById(id)).filter(Boolean);
    let current = null;
    const setActive = (id) => {
      if (id === current) return;
      current = id;
      tocLinks.forEach((a) => a.classList.toggle("active", a === byId.get(id)));
    };
    const obs = new IntersectionObserver(() => {
      // The active heading is the last one above a line 30% down the viewport.
      const line = window.innerHeight * 0.3;
      let best = targets[0];
      for (const t of targets) if (t.getBoundingClientRect().top <= line) best = t;
      if (best) setActive(best.id);
    }, { rootMargin: "0px 0px -60% 0px", threshold: [0, 1] });
    targets.forEach((t) => obs.observe(t));
  }

  // ---- reveal on scroll ----
  const reveals = [...document.querySelectorAll(".reveal")];
  // Anything already on screen at load shows at once; only later content animates in.
  reveals.forEach((el) => { if (el.getBoundingClientRect().top < window.innerHeight) el.classList.add("in"); });
  if ("IntersectionObserver" in window) {
    const ro = new IntersectionObserver((entries) => {
      entries.forEach((e) => {
        if (e.isIntersecting) { e.target.classList.add("in"); ro.unobserve(e.target); }
      });
    }, { rootMargin: "0px 0px -8% 0px" });
    reveals.forEach((el) => ro.observe(el));
  } else {
    reveals.forEach((el) => el.classList.add("in"));
  }
})();
