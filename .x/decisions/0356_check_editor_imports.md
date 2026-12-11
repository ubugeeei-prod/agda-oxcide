# Check imports against editor snapshots

The language server now uses the CLI's module-root and include-directory search.
The executable reads disk candidates. Each request receives a scoped reader,
and the workspace keeps the open source snapshots. The server derives import
paths from local file URIs and checks open overlays before asking the reader.

Each completed check retains its diagnostic and the paths it tried. This
includes transitive reads and misses that could later be satisfied by an open
document. A change to one of those paths refreshes the dependent document
against its current version. Identical bytes update the published version
without rerunning the check. Closing an overlay makes dependents read the
disk candidate again. Diagnostics in another file include that file's path
and position in the message.

The session retains no I/O callback or checked imported source snapshot in its
dependency table. A check shares the 64 MiB input budget across the root and
imports, with 16 MiB per file. It allows 4,096 candidate reads and 128 KiB
of distinct path bytes. Exhausting dependency tracking produces a resource
diagnostic and makes subsequent updates eligible to retry that document.

The subprocess case checks a transitive, unsaved edit from a percent-escaped
URI, includes with spaces, recovery on close, stale versions, identical
updates, and isolation of an unrelated document. The model describes overlay
precedence and ordered search. External file watcher events remain open work.
