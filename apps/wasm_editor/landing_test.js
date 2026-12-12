import { expect, test } from "@playwright/test";

const documentation = "https://github.com/ubugeeei-prod/agda-oxcide#readme";
const repository = "https://github.com/ubugeeei-prod/agda-oxcide";

test("names the project in a heading broken after its hyphen", async ({ page }) => {
  await page.setViewportSize({ width: 1564, height: 978 });
  await page.goto("./");
  const title = page.getByRole("heading", { level: 1 });
  await expect(title).toHaveText("agda-oxcide");

  const lines = await title.evaluate((heading) => {
    const range = document.createRange();
    range.selectNodeContents(heading);
    return new Set([...range.getClientRects()].map(({ top }) => Math.round(top))).size;
  });
  expect(lines).toBe(2);
});

test("links to the documentation and the repository", async ({ page }) => {
  await page.goto("./");
  const links = page.getByRole("navigation", { name: "Project" });
  await expect(links.getByRole("link", { name: "Documentation" })).toHaveAttribute(
    "href",
    documentation,
  );
  await expect(links.getByRole("link", { name: "GitHub" })).toHaveAttribute("href", repository);
  await expect(links.getByRole("link", { name: "Playground" })).toHaveAttribute(
    "href",
    "playground/",
  );
  await expect(page.getByRole("link", { name: "Read the documentation" })).toHaveAttribute(
    "href",
    documentation,
  );
  await expect(page.getByText(/^An Agda toolchain,\s*implemented in OxCaml\.$/)).toBeVisible();
});

test("describes the illustration", async ({ page }) => {
  await page.goto("./");
  await expect(page.getByRole("img")).toHaveAccessibleName(/^Euclid .*1663 engraving$/);
});

test("loads every resource from the site itself", async ({ page }) => {
  const hosts = new Set();
  page.on("request", (request) => {
    const url = new URL(request.url());
    if (url.protocol !== "data:") hosts.add(url.host);
  });
  await page.goto("./");
  await page.evaluate(() => document.fonts.ready);
  expect([...hosts]).toEqual([new URL(page.url()).host]);
});

test("serves the same favicon from both pages under the site base", async ({ page, request }) => {
  for (const path of ["./", "playground/"]) {
    await page.goto(path);
    const icon = page.locator('link[rel="icon"]');
    const url = await icon.evaluate((link) => link.href);
    expect(new URL(url).pathname).toBe("/agda-oxcide/favicon.svg");
    const response = await request.get(url);
    expect(response.ok()).toBe(true);
    expect(response.headers()["content-type"]).toContain("image/svg+xml");
  }
});

test("keeps the page within a 320 pixel viewport", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 568 });
  await page.goto("./");
  const { scrollWidth, clientWidth } = await page.evaluate(() => {
    const { scrollWidth, clientWidth } = document.documentElement;
    return { scrollWidth, clientWidth };
  });
  expect(scrollWidth).toBe(clientWidth);
  await expect(page.getByRole("heading", { level: 1 })).toBeInViewport({ ratio: 1 });
  await expect(page.getByRole("link", { name: "GitHub" })).toBeInViewport({ ratio: 1 });
  await expect(page.getByRole("link", { name: "Playground" })).toBeInViewport({ ratio: 1 });
});

test("shows a visible focus ring on its links", async ({ page }) => {
  await page.goto("./");
  await page.keyboard.press("Tab");
  const focused = page.getByRole("link", { name: "agx" });
  await expect(focused).toBeFocused();
  await expect(focused).toHaveCSS("outline-style", "solid");
});
