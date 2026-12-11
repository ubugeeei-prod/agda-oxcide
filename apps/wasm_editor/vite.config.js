import { cpSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";

const generated = new URL("../../_build/default/apps/wasm_editor/", import.meta.url);
const opam = process.env.OPAM_SWITCH_PREFIX ?? fileURLToPath(new URL("../../_opam/", import.meta.url));

export default defineConfig({
  base: "./",
  plugins: [{
    name: "agx-wasm-artifacts",
    apply: "build",
    writeBundle({ dir }) {
      for (const asset of ["agx_worker.bc.wasm.js", "agx_worker.bc.wasm.assets"]) {
        cpSync(new URL(asset, generated), join(dir, "backend", asset), { recursive: true });
      }
      const licenses = join(dir, "licenses");
      mkdirSync(licenses, { recursive: true });
      cpSync(new URL("../../LICENSE", import.meta.url), join(licenses, "agx.txt"));
      cpSync(new URL("./node_modules/monaco-editor/LICENSE", import.meta.url), join(licenses, "monaco.txt"));
      cpSync(new URL("./node_modules/monaco-editor/ThirdPartyNotices.txt", import.meta.url), join(licenses, "monaco_third_party.txt"));
      cpSync(join(opam, "doc", "wasm_of_ocaml-compiler", "LICENSE"), join(licenses, "wasm_of_ocaml.txt"));
    },
  }],
});
