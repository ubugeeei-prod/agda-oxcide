import { expect, test } from "@playwright/test";

test("checks an edited Agda module on a project-relative static site", async ({ page }) => {
  const wasm = page.waitForResponse(
    (response) =>
      new URL(response.url()).pathname.startsWith("/agda-oxcide/backend/") &&
      response.url().endsWith(".wasm"),
  );
  await page.goto("./");
  const status = page.getByRole("status");
  await expect(status).toHaveText("Checked");
  expect((await wasm).ok()).toBe(true);

  const editor = page.getByRole("textbox", { name: "Agda source" });
  await editor.press("ControlOrMeta+A");
  const program = `module Example where
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Word

same : primWord64ToNat (primWord64FromNat 4294967296) ≡ 4294967296
same = refl
`;
  await page.keyboard.insertText(program.replace("≡ 4294967296", "≡ 0"));
  await expect(page.getByRole("list", { name: "Diagnostics" })).toContainText("!=<");
  await expect(page.locator(".squiggly-error").first()).toBeVisible();

  await editor.press("ControlOrMeta+A");
  await page.keyboard.insertText(program);
  await expect(status).toHaveText("Checked");
  await expect(page.getByRole("list", { name: "Diagnostics" })).toBeHidden();
  await expect(page.locator(".squiggly-error")).toHaveCount(0);
});
