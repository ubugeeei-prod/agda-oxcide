# Phone playground controls and declaration navigation

Keep the phone controls on the page above the editor, where the current
check state remains visible when the diagnostics are below the fold. Give
the controls 44-pixel touch targets, wrap long source lines at narrow
widths, and use Monaco’s textarea input for coarse pointers. Let Monaco
render hover and completion popups outside the stone’s clipping boundary.

Reuse the parser’s bounded document outline through the worker’s existing
LSP session. Hover and definition lookup require a matching document
revision, an unqualified name, and one declaration with that spelling.
Completion may reuse the last outline during editing and shows up to 64
matching names. Import resolution, local binding resolution, and inferred
types will require checker support.

The browser tests emulate a Pixel 7 and exercise the diagnostic shortcut,
a Unicode symbol edit, hover, definition jumps, and completion against the
Wasm checker.
