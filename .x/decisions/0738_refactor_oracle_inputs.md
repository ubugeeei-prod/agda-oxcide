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
