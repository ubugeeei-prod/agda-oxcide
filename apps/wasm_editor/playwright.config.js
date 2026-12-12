import { defineConfig, devices } from "@playwright/test";

const baseURL = "http://127.0.0.1:4173/agda-oxcide/";

export default defineConfig({
  use: { baseURL },
  projects: [
    { name: "chromium", testMatch: ["browser_test.js", "landing_test.js"] },
    { name: "iphone", testMatch: "iphone_test.js", use: devices["iPhone 15"] },
  ],
  webServer: {
    command: "pnpm preview --host 127.0.0.1 --port 4173 --strictPort --base /agda-oxcide/",
    url: baseURL,
  },
});
