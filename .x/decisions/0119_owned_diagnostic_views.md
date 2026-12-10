# 0119: one owned diagnosis with rich, compact, and JSON views

The owner requested modern diagnostics and an RTK-like low-token view that can
be selected explicitly. Add the owned `Diag` library and `--diagnostics
rich|compact|json`; rich is the default and `--color auto|always|never` controls
ANSI. Compact constructs its one-line view directly. JSON retains structured
locations and edits rather than parsing terminal text.

Elaboration and checking errors retain their exact source snapshot, including
imported errors. Source rendering performs no extra I/O. Make the immutable
source's data kind and the owned JSON functions' portability explicit so worker
domains can produce reports safely. The compiler checks those declarations.

Source excerpts highlight byte ranges inline instead of relying on terminal
width guesses. Escape controls and bidi overrides, bound excerpt work and
output, and preserve exit statuses. Lint fixes use the same model. The renderer
does not invent fixes or semantic related locations that the checker has not
provided. Semantic recovery and richer type explanations remain separate work.

Native tests compare all views, imported source ownership, ANSI isolation,
empty and long-line spans, malformed metadata, output budgets, and lint edits.
Safe colocated models state presentation/origin invariants; handwritten native
refinement remains an open proof obligation.
