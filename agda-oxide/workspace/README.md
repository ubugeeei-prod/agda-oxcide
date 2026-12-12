# Document workspace

Keep a bounded collection of versioned source documents with typed dependency
queries for scanning, parsing, checking, proving, formatting, linting, and
UTF-16 positions. Equal source text reuses published objects; edits invalidate
the stages that read that document. All workflows retain the same token owner.

Versions increase strictly while a document is open. Rejected changes preserve
the last accepted snapshot. Closing invalidates external handles and drops the
session's reference to its graph; reopening starts fresh. Read-only URI lookup
does not allocate an identity for an unknown document.

Limits cover open documents, lifetime URI identities, URI bytes, current source
bytes, query visits, and semantic work. Cache overhead is additional to the
source-byte quota. Queries are sequential and invalidation is at document/stage
granularity. Document queries check without imports; the language server
resolves imports and applies ranged edits before it replaces a snapshot.
Declaration-level reuse and parallel scheduling are not implemented yet.

The safe model proves that a stale or equal version leaves a snapshot
untouched, that versions never go back over any sequence of changes, that
every read equals a fresh check of the current text, and that a second read or
an equal-text change does not run the checker again. A second model keeps the
sizes of the open documents and proves that opening, changing, and closing keep
the byte and document counters equal to their sum and count and within the
source, total, and document limits. Neither models URIs, identities, the
dependency graph between stages, or backdating, and neither is a refinement
proof of `workspace.ml`; the executable cases compare edited results with fresh
checks.
