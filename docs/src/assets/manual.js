/* Enhance the generated manual without changing its URLs or navigation tree. */
(() => {
  function prepareManual() {
    const root = document.querySelector("#documenter");
    const page = document.querySelector("#documenter-page");
    const sidebar = root?.querySelector(".docs-sidebar");
    const bar = root?.querySelector(".docs-navbar");
    if (!page || !bar || !sidebar || root.classList.contains("manual-ready")) return;
    root.classList.add("manual-ready");
    sidebar.id ||= "manual-chapters";
    sidebar.setAttribute("aria-label", "Documentation");
    document.getElementById("documenter-sidebar-button")?.setAttribute("aria-label", "Open menu");
    const chapterHome = sidebar.querySelector(".docs-package-name a");
    if (chapterHome) chapterHome.textContent = "AIMORA documentation";
    const toggle = document.createElement("button");
    toggle.className = "chapter-toggle";
    toggle.type = "button";
    toggle.setAttribute("aria-controls", sidebar.id);
    function showChapters(visible) {
      root.classList.toggle("wide-reading", !visible);
      toggle.setAttribute("aria-expanded", String(visible));
      toggle.textContent = visible ? "Hide menu" : "Show menu";
    }
    showChapters(true);
    toggle.addEventListener("click", () => showChapters(root.classList.contains("wide-reading")));
    bar.insertBefore(toggle, bar.querySelector(".docs-right"));

    // Keep search and section links accessible in the original sidebar on small screens.
    for (const table of page.querySelectorAll("table")) {
      const frame = document.createElement("div");
      frame.className = "table-scroll";
      table.before(frame);
      frame.append(table);
      const rows = [...table.rows];
      for (const header of rows[0]?.cells || []) {
        const cells = rows.slice(1).map(row => row.cells[header.cellIndex]);
        if (cells.length && cells.every(cell => cell && /^[+−-]?[0-9][0-9,.]*(?:e[+-]?\d+)?%?$/i.test(cell.textContent.trim()))) {
          for (const cell of [header, ...cells]) cell.classList.add("numeric");
        }
      }
      const hint = document.createElement("p");
      hint.className = "table-hint";
      hint.textContent = "Scroll sideways to see all columns →";
      frame.before(hint);
      function fit() {
        const wide = frame.scrollWidth > frame.clientWidth + 1;
        hint.hidden = !wide;
        frame.tabIndex = wide ? 0 : -1;
        if (wide) frame.setAttribute("aria-label", hint.textContent);
        else frame.removeAttribute("aria-label");
      }
      fit();
      if (window.ResizeObserver) new ResizeObserver(fit).observe(frame);
    }
    const headings = [...page.querySelectorAll(":scope > h2[id]")];
    if (headings.length < 3 || page.querySelector("#AIMORA-documentation, #Examples, #case-browser")) return;
    const outline = document.createElement("nav");
    outline.className = "page-outline";
    outline.setAttribute("aria-label", "On this page");
    const title = document.createElement("strong");
    title.textContent = "On this page";
    outline.append(title);
    const links = headings.map(heading => {
      const a = document.createElement("a");
      a.href = "#" + heading.id;
      a.textContent = (heading.querySelector(".docs-heading-anchor") || heading).textContent.trim();
      outline.append(a);
      return a;
    });
    page.before(outline);
    root.classList.add("has-outline");
    let current = -1;
    function trackSection() {
      if (!outline.offsetWidth) return;
      let index = headings.findLastIndex(h => h.getBoundingClientRect().top <= 114);
      if (window.innerHeight + scrollY >= document.documentElement.scrollHeight - 2) index = links.length - 1;
      if (current === index) return;
      links[current]?.removeAttribute("aria-current");
      current = index;
      const link = links[current];
      if (!link) return;
      link.setAttribute("aria-current", "location");
      if (link.offsetTop < outline.scrollTop || link.offsetTop + link.offsetHeight > outline.scrollTop + outline.clientHeight)
        outline.scrollTop = Math.max(0, link.offsetTop - 48);
    }
    let pending = false;
    function refresh() {
      if (!pending) requestAnimationFrame(() => { pending = false; trackSection(); });
      pending = true;
    }
    for (const event of ["scroll", "resize", "load", "hashchange"]) window.addEventListener(event, refresh, {passive:true});
    toggle.addEventListener("click", refresh);
    refresh();
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", prepareManual);
  else prepareManual();
})();
