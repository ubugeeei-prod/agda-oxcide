# agx Playground

The static Monaco page starts the agx language server inside a browser worker.
It checks one editable module and shows the server's versioned UTF-16
diagnostics. The checker can read its embedded Agda builtin modules. The
worker has no project filesystem.

The TypeScript entrypoint wires the editor to the checker. `src/editor.ts`
owns the Monaco configuration and markers. `src/checker.ts` schedules edits
and accepts diagnostics for the current document version. The diagnostics view
renders checker state into the page, and `public/backend/worker.js` adapts the
browser worker to agx's LSP entrypoint.

## Build and verify

With the repository toolchain from `./x setup`, install Binaryen 119 or later,
Node.js 24.11 or later in the 24 series, and the pinned pnpm version. The app
uses Vite+ for formatting, lint, type checking, the build, and preview.
Run these commands from the repository root. [Package pins](package.json)

```sh
opam install --switch=. --yes 'wasm_of_ocaml-compiler.6.4.1+ox'
opam exec --switch=. -- dune build --profile wasm apps/wasm_editor/agx_worker.bc.wasm.js
pnpm --dir apps/wasm_editor install --frozen-lockfile
pnpm --dir apps/wasm_editor check
pnpm --dir apps/wasm_editor build
pnpm --dir apps/wasm_editor exec playwright install chromium
pnpm --dir apps/wasm_editor test
```

The deployable directory is `apps/wasm_editor/dist/`. Serve it over HTTP and
keep the JavaScript loader beside its generated Wasm assets. The browser test
serves the build under `/agda-oxcide/`, checks an embedded Nat import, and
edits a Word64 proof from a false equality to a checked one. It verifies the
downloaded Wasm and the appearance and removal of a Monaco diagnostic marker.

The Wasm build uses the pinned OxCaml fork of Wasm_of_ocaml. Its
`--enable=portable-int` flag preserves the native 63-bit integer semantics
needed by the lexer, parser, LSP, and literal checker. The default Wasm
integer mode is 31-bit and truncated their constants during compilation.
[array_local.wat](array_local.wat) forwards the missing local-array primitive
to the same generic allocator used by `Array.make` on the garbage-collected
Wasm heap. Checking the imported builtin module in the browser exercises this
path. [Wasm_of_ocaml overview](https://ocsigen.org/js_of_ocaml/latest/js_of_ocaml/wasm_overview.html)

The build carries the agx, Monaco, and Wasm_of_ocaml license notices in
`dist/licenses/`. The compiler and standard library are from the
[pinned OxCaml source](https://github.com/oxcaml/oxcaml/tree/5b5f19c242ee617ba50e88a43d89fb45afb744bd).

## GitHub Pages

The Wasm editor workflow builds and tests changes to the checker and app on
`main` and retains a Pages artifact. To publish, enable GitHub Actions as the
repository's Pages source, then dispatch the Wasm editor workflow on `main`
with its `deploy` input enabled. The deploy job uses the artifact from the
same tested run.
