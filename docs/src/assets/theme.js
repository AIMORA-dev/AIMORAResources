// The manual and website share Documenter's existing choice on the same origin.
(() => {
  const key = "documenter-theme";
  const media = matchMedia("(prefers-color-scheme: dark)");
  const root = document.documentElement;
  let temporary;
  function preference() {
    if (temporary) return temporary;
    try { return localStorage.getItem(key) || "auto"; }
    catch { return "auto"; }
  }
  function apply() {
    const value = preference();
    const dark = value === "auto" ? media.matches : /dark|frappe|macchiato|mocha/.test(value);
    root.dataset.aimoraTheme = dark ? "dark" : "light";
    const control = document.querySelector(".theme-choice");
    if (control) control.value = value === "auto" ? "auto" : dark ? "documenter-dark" : "documenter-light";
    const picker = document.getElementById("documenter-themepicker");
    if (!picker) return;
    picker.value = value;
    if (!temporary && typeof window.set_theme_from_local_storage === "function") {
      window.set_theme_from_local_storage();
    } else {
      const active = value === "auto" ? "documenter-" + root.dataset.aimoraTheme : value;
      root.className = "theme--" + active;
      document.querySelectorAll(".docs-theme-link").forEach(link => {
        link.disabled = link.dataset.themeName !== active;
      });
    }
  }
  apply();
  document.addEventListener("DOMContentLoaded", () => {
    const nav = document.querySelector(".aimora-site nav");
    if (!nav) return;
    const select = document.createElement("select");
    select.className = "theme-choice";
    select.setAttribute("aria-label", "Color theme");
    select.title = "Color theme";
    select.add(new Option("System", "auto"));
    select.add(new Option("Light", "documenter-light"));
    select.add(new Option("Dark", "documenter-dark"));
    nav.append(select);
    select.addEventListener("change", () => {
      try {
        if (select.value === "auto") localStorage.removeItem(key);
        else localStorage.setItem(key, select.value);
      } catch { temporary = select.value; }
      apply();
    });
    document.getElementById("documenter-themepicker")?.addEventListener("change", () => setTimeout(apply, 0));
    apply();
  });
  media.addEventListener("change", () => { if (preference() === "auto") apply(); });
  window.addEventListener("storage", event => { if (event.key === key || !event.key) apply(); });
  window.addEventListener("pageshow", apply);
})();
