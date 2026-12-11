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
GitHub Pages is disabled. The supported Wasm runtime and its compatibility
with the pinned OxCaml toolchain remain to be demonstrated.
