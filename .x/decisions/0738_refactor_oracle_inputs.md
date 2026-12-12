# Share oracle input preparation

The owned feature and upstream Agda suites both need a private include tree
per case. Keep dependency selection with each suite and copy the selected
paths through one helper. This keeps relative imports and file bytes intact
while preventing an undeclared sibling or an interface written by another
case from affecting the result. Source discovery and the two owned fixture
walks also share one deterministic directory ordering.

The verifier test runs a stand-in for Agda against a selected source, a
declared import in another directory with CRLF line endings and an undeclared
sibling. It checks the two file contents and the sibling's absence.
`dune build -j 2 @.x/verify/runtest @.x/verify/fmt` passed. In the same
checkout the generated feature, upstream acceptance and upstream rejection
rules were byte-identical to those generated at `e3b39e6c`.

## Resolve upstream paths during discovery

Previously each consumer had to supply the suite directory again. That
allowed a rule or oracle invocation to choose a different tree from the one
used to check dependency paths and discover flags. Store the suite-relative
source under the same test root as its imports and flags. Derive the first
Agda include directory from that source before canonicalizing it.

The dependency parser returns errors to the inventory reader, which attaches
the file and physical line number. Tests cover a duplicate after blank and
comment lines, a surplus dependency column and both suite paths in generated
rules. The same focused checks and three byte comparisons passed again.

## Keep warning parsing separate from oracle execution

Parse the inventory list in order, returning failure at the first malformed
warning. Error codes may contain dots while warning codes may not. The same
code parser takes that choice explicitly. Extract headers for the selected
source once, then match each expected code and optional start point against
those headers. This keeps process status and diagnostic reporting outside
the matching logic.

A mixed list test places empty codes, a dotted code, zero coordinates and
an incomplete position between valid expectations. Each input must fail at
the inventory row. All 20 verifier cases passed.
