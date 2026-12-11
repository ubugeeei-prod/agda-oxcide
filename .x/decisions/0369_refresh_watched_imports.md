# Refresh watched imports at the host boundary

The LSP session accepts file-change notifications as input values. A client
supporting dynamic registration gets one workspace Agda watcher request after
initialization. A batch is parsed before any recheck, deduplicated by local
path, and intersected with the paths already recorded by open checks. Closed
imports change diagnostics at the dependents' current document versions.
Created paths retry prior misses, and open overlays retain precedence.

The native CLI's existing typed LSP effect starts the stdio adapter. The
adapter owns framing and import reads. The message-level LSP entry points
borrow the host's reader and keep only values and workspace state across
messages. The test drives the same entry points against an in-memory file
view. The WebAssembly transport and its host adapter are future work.

[Watched files](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.17/workspace/didChangeWatchedFiles.md)
