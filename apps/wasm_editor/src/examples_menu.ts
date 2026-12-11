import type { Example } from "./examples";

export type ExamplesMenu = {
  /** The page element that carries `data-examples-open`, as the design CSS expects. */
  workbench: HTMLElement;
  toggle: HTMLButtonElement;
  panel: HTMLElement;
  list: HTMLElement;
};

/**
 * Opens the examples list from its toggle and reports the chosen example.
 * Escape and a click elsewhere close the list; Escape returns focus to the
 * toggle.
 */
export function connectExamplesMenu(
  { workbench, toggle, panel, list }: ExamplesMenu,
  examples: readonly Example[],
  choose: (example: Example) => void,
) {
  function setOpen(open: boolean) {
    workbench.dataset.examplesOpen = String(open);
    toggle.setAttribute("aria-expanded", String(open));
  }

  const buttons = examples.map((example) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "example-button";
    button.dataset.example = example.id;
    const title = document.createElement("span");
    title.className = "example-title";
    title.textContent = example.title;
    const description = document.createElement("span");
    description.className = "example-description";
    description.textContent = example.description;
    button.append(title, description);
    button.addEventListener("click", () => {
      setOpen(false);
      toggle.focus();
      choose(example);
    });
    return button;
  });
  list.replaceChildren(...buttons);

  toggle.addEventListener("click", () => {
    const open = toggle.getAttribute("aria-expanded") !== "true";
    setOpen(open);
    if (open) (buttons.find((button) => button.ariaCurrent) ?? buttons[0])?.focus();
  });
  panel.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;
    setOpen(false);
    toggle.focus();
  });
  document.addEventListener("pointerdown", ({ target }) => {
    if (target instanceof Node && !panel.contains(target) && !toggle.contains(target)) {
      setOpen(false);
    }
  });
  setOpen(false);

  /** Marks the example shown in the editor. */
  return (current: Example) => {
    for (const button of buttons) {
      if (button.dataset.example === current.id) button.setAttribute("aria-current", "page");
      else button.removeAttribute("aria-current");
    }
  };
}
