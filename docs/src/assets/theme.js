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

// The Center owns the login. Only the avatar is available to this header.
(() => {
  const origin = "https://aimora-access.ahmelkholy.workers.dev";
  const storage = "aimora-photo";
  let ticket = location.hash.match(/^#aimora-photo=([a-f0-9]{64})$/)?.[1];
  if (ticket) history.replaceState(history.state, "", location.pathname + location.search);
  let generation = 0, expires, objectURL, refreshTimer;
  function clearPhoto(link) {
    clearTimeout(expires);
    link.querySelector(".aimora-avatar")?.remove();
    if (objectURL) URL.revokeObjectURL(objectURL);
    objectURL = undefined;
  }
  async function refresh() {
    const link = document.querySelector('.aimora-site nav a[href="' + origin + '/account"]');
    if (!link || document.hidden) return;
    const run = ++generation;
    let key = "";
    try { key = sessionStorage.getItem(storage) || localStorage.getItem(storage) || ""; } catch {}
    const body = ticket || key;
    ticket = undefined;
    try {
      const response = await fetch(origin + "/site-photo", {
        method: "POST", credentials: "include", cache: "no-store",
        headers: { "Content-Type": "text/plain" }, body
      });
      if (run !== generation) return;
      clearPhoto(link);
      const ttl = Number(response.headers.get("X-Photo-Expires")) * 1000 - Date.now();
      if (response.status !== 200 || !(ttl > 0)) {
        if (response.status === 204) try {
          sessionStorage.removeItem(storage);
          if (localStorage.getItem(storage) === key) localStorage.removeItem(storage);
        } catch {}
        return;
      }
      const issued = response.headers.get("X-Photo-Key");
      // This key can display only an avatar. Center checks the session on every use.
      if (issued) try {
        sessionStorage.removeItem(storage);
        localStorage.removeItem(storage);
        const store = ttl > 1200000 ? localStorage : sessionStorage;
        store.setItem(storage, issued);
      } catch {}
      const avatar = document.createElement("span");
      avatar.className = "aimora-avatar";
      avatar.setAttribute("aria-hidden", "true");
      link.prepend(avatar);
      const image = new Image(32, 32);
      image.alt = "";
      image.referrerPolicy = "no-referrer";
      image.onerror = () => image.remove();
      image.onload = () => { if (run === generation) avatar.append(image); };
      expires = setTimeout(() => {
        if (run !== generation) return;
        generation++;
        clearPhoto(link);
        if (ttl > 1200000) schedule();
      }, Math.min(ttl, 1200000));
      const type = response.headers.get("Content-Type") || "";
      if (type.startsWith("application/json")) {
        const { github, linkedin } = await response.json();
        if (run === generation && /^\d+$/.test(github)) image.src = "https://avatars.githubusercontent.com/u/" + github + "?s=96";
        else if (run === generation && typeof linkedin === "string" && linkedin.length <= 2048) {
          const photo = new URL(linkedin);
          if (photo.origin === "https://media.licdn.com" && !photo.username && !photo.password &&
              photo.pathname.startsWith("/dms/image/")) image.src = photo.href;
        }
      } else if (["image/bmp", "image/svg+xml"].includes(type)) {
        const blob = await response.blob();
        if (run === generation) image.src = objectURL = URL.createObjectURL(blob);
      }
    } catch { if (run === generation) clearPhoto(link); }
  }
  function schedule() {
    clearTimeout(refreshTimer);
    refreshTimer = setTimeout(refresh, 60);
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", schedule);
  else schedule();
  window.addEventListener("pageshow", e => { if (e.persisted) schedule(); });
  document.addEventListener("visibilitychange", () => { if (!document.hidden) schedule(); });
})();
