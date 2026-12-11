import { execFileSync } from "node:child_process";
import { cpSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite-plus";

const generated = new URL("../../_build/default/apps/wasm_editor/", import.meta.url);
const opam =
  process.env.OPAM_SWITCH_PREFIX ?? fileURLToPath(new URL("../../_opam/", import.meta.url));

// The commit shown in the colophon: GitHub Actions names it, and a local build
// asks Git. A build outside a checkout shows none.
function buildCommit() {
  if (process.env.GITHUB_SHA) return process.env.GITHUB_SHA;
  try {
    return execFileSync("git", ["rev-parse", "HEAD"], { encoding: "utf8" }).trim();
  } catch {
    return "";
  }
}

const fontLicenses = [
  ["@fontsource-variable/archivo", "archivo.txt"],
  ["@fontsource-variable/source-serif-4", "source_serif_4.txt"],
  ["@fontsource-variable/source-sans-3", "source_sans_3.txt"],
  ["@fontsource/juliamono", "juliamono.txt"],
] as const;

// The landing page is the site root and the playground lives in its own
// directory, with the checker worker beside it.
const pages = {
  landing: fileURLToPath(new URL("index.html", import.meta.url)),
  playground: fileURLToPath(new URL("playground/index.html", import.meta.url)),
};

export default defineConfig({
  base: "./",
  build: { rolldownOptions: { input: pages } },
  define: { "import.meta.env.AGX_COMMIT": JSON.stringify(buildCommit()) },
  test: { include: ["src/**/*_test.ts"] },
  fmt: { ignorePatterns: ["dist/**", "playwright-report/**", "test-results/**"] },
  lint: { options: { typeAware: true, typeCheck: true } },
  plugins: [
    {
      name: "agx-wasm-artifacts",
      apply: "build",
      writeBundle({ dir }) {
        if (!dir) throw new Error("The Wasm editor build requires an output directory");
        for (const asset of ["agx_worker.bc.wasm.js", "agx_worker.bc.wasm.assets"]) {
          cpSync(new URL(asset, generated), join(dir, "playground", "backend", asset), {
            recursive: true,
          });
        }
        const licenses = join(dir, "licenses");
        mkdirSync(licenses, { recursive: true });
        cpSync(new URL("../../LICENSE", import.meta.url), join(licenses, "agx.txt"));
        cpSync(
          new URL("./node_modules/monaco-editor/LICENSE", import.meta.url),
          join(licenses, "monaco.txt"),
        );
        cpSync(
          new URL("./node_modules/monaco-editor/ThirdPartyNotices.txt", import.meta.url),
          join(licenses, "monaco_third_party.txt"),
        );
        for (const [font, notice] of fontLicenses) {
          cpSync(
            new URL(`./node_modules/${font}/LICENSE`, import.meta.url),
            join(licenses, notice),
          );
        }
        cpSync(
          join(opam, "doc", "wasm_of_ocaml-compiler", "LICENSE"),
          join(licenses, "wasm_of_ocaml.txt"),
        );
      },
    },
  ],
});
