# 0383: Deliver the language server and browser editor in parallel

The native server already accepts UTF-16 range changes (`7c2977e`), tracks
watched imports (`c216bc4`), and accepts one message at a time via `Lsp.handle`
or `Lsp.receive`. The current server advertises document formatting, and the
tree at `7e02d9d` has no browser editor build.

The language server lane owns `agda-oxcide/lsp/`, including its tests. The
first increment exposes range formatting using the existing formatter and
position index. Verify the advertised capability and resulting edits with
Unicode and CRLF input. The current workspace query and transport interfaces
allow this increment to run in the native server.

The browser editor lane owns `apps/wasm_editor/` and
`.github/workflows/wasm_editor_pages.yml`. First prove that the pinned compiler
can build the checker for browser WebAssembly. Then use Monaco Editor to edit
an Agda document and render diagnostics produced by the compiled checker.
Verify diagnostic appearance and clearing in a browser, with assets loading
under a GitHub Pages project path. Publish the verified static artifact to the
repository's GitHub Pages site.

Each lane starts in its own worktree from the latest `main`. The integrator
reviews shared interface or toolchain changes, applies verified commits to
current `main`, and pushes them in order. A browser toolchain probe runs before
adding a publication workflow. As of `7e02d9d`, the repository reports that
GitHub Pages is disabled.

## Verification

`dfcbbf1` adds range formatting. A native stdio replay returned exactly one
edit for a UTF-16 selection on a CRLF document containing an emoji. Applying
it removed the selected line's trailing spaces and retained the other line.

The default WasmGC integer representation truncated constants in the lexer
and LSP validation, preventing ordinary requests. Wasm_of_ocaml `6.4.1+ox`
with portable integers keeps the checker on its existing 63-bit integer
path. The Wasm runtime resolves OxCaml's local array allocation through its
GC allocator. A Chromium test under `/agda-oxcide/` loads the Wasm, checks an
embedded Nat import, and observes an error marker appear and clear when a
Word64 equality is edited. This is browser integration evidence for those
cases.

The GitHub Actions deployment from `3bcbaef` built and tested the artifact
with pinned Binaryen 129 before publishing it. The same Playwright test passed
against the public site. [Deployment run](https://github.com/ubugeeei-prod/agda-oxcide/actions/runs/48751611228) ·
[Playground](https://ubugeeei-prod.github.io/agda-oxcide/)

## Browser client structure

Vite+ runs formatting, lint, TypeScript checking, and the static build from
the editor package. The entrypoint composes a Monaco adapter, a diagnostics
view, and a check scheduler. The scheduler keeps one version in flight and
only renders a reply for the current document version. The classic browser
worker owns the LSP session and loads the generated Wasm runtime alongside
its assets. Playwright still runs against the built site at `/agda-oxcide/`.
