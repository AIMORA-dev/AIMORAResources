(() => {
  function init() {
    const root = document.getElementById("case-browser");
    if (!root) return;
    const tools = root.querySelector(".case-tools");
    const query = root.querySelector("#case-search");
    const selects = [...tools.querySelectorAll("select")];
    const rows = [...root.querySelectorAll("details.case-item")].map(node => ({
      node, text: node.textContent.toLowerCase().replace(/[_-]/g, " ")
    }));
    function filter() {
      const words = query.value.toLowerCase().split(/[\s_-]+/).filter(Boolean);
      let count = 0;
      for (const {node, text} of rows) {
        const show = words.every(word => text.includes(word)) && selects.every(
          field => !field.value || field.value === node.dataset[field.id.slice(5)]
        );
        node.hidden = !show;
        if (show) count++;
      }
      root.querySelector("#case-count").textContent = count
        ? count + " of " + rows.length + " cases" : "No matches. Clear filters or use a shorter search.";
    }
    tools.addEventListener("input", filter);
    tools.addEventListener("change", filter);
    root.querySelector("#case-clear").addEventListener("click", () => {
      query.value = "";
      selects.forEach(field => field.selectedIndex = 0);
      filter();
      query.focus();
    });
    function reveal() {
      const item = document.getElementById(location.hash.slice(1));
      if (item && item.classList.contains("case-item")) {
        if (item.hidden) {
          query.value = "";
          selects.forEach(field => field.selectedIndex = 0);
          filter();
        }
        item.open = true;
        item.scrollIntoView();
      }
    }
    tools.hidden = false;
    const collection = root.querySelector("#case-collection");
    collection.value = "Selected cases";
    // A typed search covers the archive too.
    query.addEventListener("input", () => {
      if (query.value && collection.value === "Selected cases") collection.value = "";
    });
    filter();
    reveal();
    window.addEventListener("hashchange", reveal);
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init);
  else init();
})();
