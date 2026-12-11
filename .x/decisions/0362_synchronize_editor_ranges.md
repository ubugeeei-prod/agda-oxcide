# Synchronize UTF-16 editor ranges

The editor work follows the existing language-server IO and synchronization
changes. The concurrent upstream work visible before this change concerns
compatibility and elaboration.

The server advertises incremental synchronization. Each change is parsed as
a complete snapshot or a range with replacement text. A range reads the
snapshot produced by the preceding change, with UTF-16 columns converted
by the existing index. A complete snapshot resets the batch's current text.
The workspace receives only the final result, so a failed edit cannot publish
a partial check or refresh import dependents.

Range application shares a 64 MiB budget for the sum of the source sizes
before and after each range, bounding repeated indexing and copying. The
workspace also limits each intermediate range result to the space available
for the document. Identical replacements can reuse the snapshot and its
position index. The source store still uses flat immutable snapshots.

For short offsets, a bounded scan resolves UTF-16 positions directly within
the first 4 KiB. Later offsets use the existing position index. This keeps
materialization of a whole-document index off the short-edit path.

The protocol permits clamping past the end of a line and provides
`rangeLength` as deprecated metadata. The range drives the replacement.
[Change events](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.17/textDocument/didChange.md) ·
[Positions](https://github.com/microsoft/language-server-protocol/blob/gh-pages/_specifications/lsp/3.17/types/position.md)
