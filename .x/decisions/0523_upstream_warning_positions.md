# Match upstream warning start positions

Require `Code@line:column` when a fixture exercises the placement of a
diagnostic. The oracle reads the start of Agda's printed source range. The
native test reads the position in agx's compact diagnostic. Each comparison
also requires the selected source and exact warning category. The ten
warning fixtures cover fourteen distinct positions, including four
`EmptyField` diagnostics in `Issue3803.agda`. The inventory also accepts
category-only expectations. Warning order, range ends, and duplicate
diagnostics remain outside this inventory's checks.

Agda anchors `OpenImportPrivate` at the `public` modifier on each open or
import. Its directive parser combines repeated public flags by keeping the
first range. Store the first keyword token in the parsed directive and use
its presence for scope export and its position for the diagnostic. The
lossless tree still retains every token. The change moves agx's diagnostic in
`Issue760.agda` from `23:1` to `27:10`, matching Agda 2.8.0.

The declaration warning regression checks both an open with a repeated
modifier and an open import, including the six-byte keyword range. The
verifier regression rejects a matching category at column 10 when column 1
is expected. Direct native checks confirm that the old `Issue760.agda`
position and a changed `Issue3803.agda` column fail.
