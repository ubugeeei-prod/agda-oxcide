import { expect, test } from "@playwright/test";
import { examples } from "./src/examples.ts";

const [, ...correct] = examples;

async function replaceSource(page, text) {
  const editor = page.getByRole("textbox", { name: "Agda source" });
  await editor.press("ControlOrMeta+A");
  await page.keyboard.insertText(text);
}

test("shows the example's mistake on first load and checks its correction", async ({ page }) => {
  const wasm = page.waitForResponse(
    (response) =>
      new URL(response.url()).pathname.startsWith("/agda-oxcide/playground/backend/") &&
      response.url().endsWith(".wasm"),
  );
  await page.goto("playground/");
  const status = page.getByRole("status");
  const diagnostics = page.getByRole("list", { name: "Diagnostics" });
  await expect(status).toHaveText("1 error");
  expect((await wasm).ok()).toBe(true);
  await expect(diagnostics.getByRole("listitem")).toHaveCount(1);
  await expect(diagnostics).toContainText("15:18");
  await expect(diagnostics).toContainText("Vec A n !=< Vec A (n + 0)");
  await expect(page.locator(".squiggly-error")).toHaveCount(1);

  // Selecting the diagnostic selects `ys` on line 15. The statement of the
  // length is at the end of the line above it.
  await diagnostics.getByRole("button").click();
  const editor = page.getByRole("textbox", { name: "Agda source" });
  await expect(editor).toBeFocused();
  await editor.press("ArrowUp");
  await editor.press("End");
  for (let i = 0; i < "n + m)".length; i++) await editor.press("Shift+ArrowLeft");
  await page.keyboard.type("m + n)");
  await expect(page.locator(".monaco-editor .view-lines")).toContainText(
    "Vec A m → Vec A n → Vec A (m + n)",
  );
  await expect(status).toHaveText("Checked");
  await expect(diagnostics).toBeHidden();
  await expect(page.getByText("No diagnostics for this revision.")).toBeVisible();
  await expect(page.locator(".squiggly-error")).toHaveCount(0);
});

test("checks every curated example from the menu", async ({ page }) => {
  await page.goto("playground/");
  const status = page.getByRole("status");
  await expect(status).toHaveText("1 error");
  const menu = page.getByRole("combobox", { name: "Example" });
  for (const { id } of correct) {
    await menu.selectOption(id);
    await expect(status).toHaveText("Checked");
    await expect(page.getByRole("list", { name: "Diagnostics" })).toBeHidden();
  }
});

test("reports a Word64 equality and clears it when corrected", async ({ page }) => {
  await page.goto("playground/");
  const status = page.getByRole("status");
  await expect(status).toHaveText("1 error");
  const program = `module Example where
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Word

same : primWord64ToNat (primWord64FromNat 4294967296) ≡ 4294967296
same = refl
`;
  await replaceSource(page, program.replace("≡ 4294967296", "≡ 0"));
  await expect(page.getByRole("list", { name: "Diagnostics" })).toContainText("!=<");
  await expect(page.locator(".squiggly-error").first()).toBeVisible();

  await replaceSource(page, program);
  await expect(status).toHaveText("Checked");
  await expect(page.locator(".squiggly-error")).toHaveCount(0);
});

test("translates Agda input abbreviations while typing", async ({ page }) => {
  await page.goto("playground/");
  await expect(page.getByRole("status")).toHaveText("1 error");
  const editor = page.getByRole("textbox", { name: "Agda source" });
  await editor.press("ControlOrMeta+A");
  await editor.press("Delete");
  await page.keyboard.type("module Example where\n\nopen import Agda.Builtin.Nat\n\n");
  await page.keyboard.type("\\bN : Set\n\\bN");
  await page.keyboard.press("Tab");
  await page.keyboard.type(" = Nat\n\n");
  await page.keyboard.type("twice : \\bN");
  await page.keyboard.press("Tab");
  await page.keyboard.type(" \\to \\bN");
  await page.keyboard.press("Tab");
  await page.keyboard.type("\ntwice n = n + n\n");
  const lines = page.locator(".monaco-editor .view-lines");
  await expect(lines).toContainText("ℕ : Setℕ = Nat");
  await expect(lines).toContainText("twice : ℕ → ℕ");
  await expect(page.getByRole("status")).toHaveText("Checked");

  await page.keyboard.type("\\Gl ");
  await expect(lines).toContainText("λ");
  await editor.press("ControlOrMeta+Z");
  await expect(lines).toContainText("\\Gl");
  await expect(lines).not.toContainText("λ");
});

test("shows the playground title and repository link in a narrow header", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 720 });
  await page.goto("playground/");
  const header = page.getByRole("banner");
  const title = header.getByRole("heading", { name: "agx Playground" });
  const repository = header.getByRole("link", { name: "GitHub" });

  await expect(title).toBeInViewport({ ratio: 1 });
  await expect(repository).toBeInViewport({ ratio: 1 });
  await expect(repository).toHaveAttribute("href", "https://github.com/ubugeeei-prod/agda-oxcide");
});

test("switches to the dark theme and remembers the choice", async ({ page }) => {
  await page.emulateMedia({ colorScheme: "light" });
  await page.goto("playground/");
  const background = () =>
    page.evaluate(() => getComputedStyle(document.documentElement).backgroundColor);
  expect(await background()).toBe("rgb(244, 242, 235)");

  await page.getByRole("radio", { name: "Dark" }).check();
  expect(await background()).toBe("rgb(22, 21, 19)");
  await expect(page.locator(".monaco-editor").first()).toHaveClass(/vs-dark/);

  await page.reload();
  await expect(page.getByRole("radio", { name: "Dark" })).toBeChecked();
  expect(await background()).toBe("rgb(22, 21, 19)");
});
