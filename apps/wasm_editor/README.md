# agx Playground

The static Monaco page starts the agx language server inside a browser worker.
It checks one editable module and shows the server's versioned UTF-16
diagnostics. The checker can read its embedded Agda builtin modules. The
worker has no project filesystem.

The page opens on a module about length-indexed vectors with one deliberate
index mistake, so the first check shows a diagnostic. The examples menu holds
that module and three correct ones. Every example is checked by agx in the
browser test and by the pinned upstream Agda.

## Modules

The TypeScript entrypoint `src/main.ts` composes the page.

- `src/checker.ts` schedules edits and accepts diagnostics for the current
  document version.
- `src/editor.ts` owns the Monaco configuration, markers, and the input
  method binding. `src/agda_language.ts` holds the lexical grammar.
- `src/input_method.ts` translates `\abbreviation` to its symbol with a
  subset of Agda's Emacs input method. Space keeps the space and Tab is
  consumed. Undo restores the abbreviation.
  [Unit tests](src/input_method_test.ts)
- `src/themes.ts` and `style.css` share one palette for the day and night
  themes. `src/color_scheme.ts` follows the system scheme until the reader
  picks one, and remembers that choice.
- `src/status_readout.ts` and `src/diagnostics_view.ts` render the check
  state. The readout shows the time from a request to its reply as measured by
  the page. Selecting a diagnostic moves the editor to its range.
- `src/examples.ts` holds the curated modules.
- `public/backend/worker.js` adapts the browser worker to agx's LSP entrypoint.

[Design record](../../.x/decisions/0458_playground_typography.md)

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
pnpm --dir apps/wasm_editor unit
pnpm --dir apps/wasm_editor build
pnpm --dir apps/wasm_editor exec playwright install chromium
pnpm --dir apps/wasm_editor test
```

The deployable directory is `apps/wasm_editor/dist/`. Serve it over HTTP and
keep the JavaScript loader beside its generated Wasm assets. The browser test
serves the build under `/agda-oxcide/` and verifies the downloaded Wasm. It
expects the opening module's diagnostic and error marker, corrects the index,
and expects a clean check. It checks every other example from the menu, edits
a Word64 proof from a false equality to a checked one, types input method
abbreviations, and switches and restores the theme. The build embeds the
current commit from `GITHUB_SHA` or Git for the colophon.

The Wasm build uses the pinned OxCaml fork of Wasm_of_ocaml. Its
`--enable=portable-int` flag preserves the native 63-bit integer semantics
needed by the lexer, parser, LSP, and literal checker. The default Wasm
integer mode is 31-bit and truncated their constants during compilation.
[array_local.wat](array_local.wat) forwards the missing local-array primitive
to the same generic allocator used by `Array.make` on the garbage-collected
Wasm heap. Checking the imported builtin module in the browser exercises this
path. [Wasm_of_ocaml overview](https://ocsigen.org/js_of_ocaml/latest/js_of_ocaml/wasm_overview.html)

The build carries the agx, Monaco, Wasm_of_ocaml, and font license notices in
`dist/licenses/`. The page is set in Source Serif 4, Source Sans 3, and
JuliaMono, all under the SIL Open Font License and installed from pinned
Fontsource packages. The page makes no font requests to other hosts. The compiler and standard library are from the
[pinned OxCaml source](https://github.com/oxcaml/oxcaml/tree/5b5f19c242ee617ba50e88a43d89fb45afb744bd).

## GitHub Pages

The Wasm editor workflow builds and tests changes to the checker and app on
`main` and retains a Pages artifact. To publish, enable GitHub Actions as the
repository's Pages source, then dispatch the Wasm editor workflow on `main`
with its `deploy` input enabled. The deploy job uses the artifact from the
same tested run.
