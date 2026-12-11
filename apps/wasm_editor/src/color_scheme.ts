import type { Scheme } from "./themes";

export type Preference = "system" | Scheme;

const storageKey = "agx-playground-theme";
const darkQuery = "(prefers-color-scheme: dark)";

function stored(): Preference {
  try {
    const value = localStorage.getItem(storageKey);
    return value === "light" || value === "dark" ? value : "system";
  } catch {
    return "system";
  }
}

function store(preference: Preference) {
  try {
    if (preference === "system") localStorage.removeItem(storageKey);
    else localStorage.setItem(storageKey, preference);
  } catch {
    // Storage may be unavailable; the choice then lasts for this page only.
  }
}

/**
 * Follows the system color scheme until the reader picks one with the theme
 * radio buttons, and reports every change of the effective scheme.
 */
export function connectColorScheme(
  choices: Iterable<HTMLInputElement>,
  apply: (scheme: Scheme) => void,
) {
  const media = window.matchMedia(darkQuery);
  let preference = stored();

  function update() {
    const scheme: Scheme =
      preference === "system" ? (media.matches ? "dark" : "light") : preference;
    const root = document.documentElement;
    if (preference === "system") delete root.dataset.theme;
    else root.dataset.theme = preference;
    apply(scheme);
  }

  for (const choice of choices) {
    choice.checked = choice.value === preference;
    choice.addEventListener("change", () => {
      if (!choice.checked) return;
      preference = choice.value === "light" || choice.value === "dark" ? choice.value : "system";
      store(preference);
      update();
    });
  }
  media.addEventListener("change", update);
  update();
}
