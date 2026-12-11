import { defineConfig } from "@playwright/test";

const baseURL = "http://127.0.0.1:4173/agda-oxcide/";

export default defineConfig({
  testMatch: ["browser_test.js", "landing_test.js"],
  use: { baseURL },
  webServer: {
    command: "pnpm preview --host 127.0.0.1 --port 4173 --strictPort --base /agda-oxcide/",
    url: baseURL,
  },
});
