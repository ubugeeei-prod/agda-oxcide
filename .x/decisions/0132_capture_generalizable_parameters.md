# Capture declaring parameters in generalizable types

A variable declaration now retains the names and telescope spine of its
lexical context. Its type is checked with those names over the current
values of those same slots. A matching telescope tail identifies the
slots even when a nested module binds another parameter of the same
spelling. A use in an unrelated module context needs argument
specialization beyond this change and reports an explicit diagnostic.

Telescope generalization exposes only the dependencies found in the
declaration's scope. A level already introduced by an earlier parameter
is shared with later types. Each otherwise independent level is bound
with the variable that requires it.

The colocated Agda example uses a captured natural number while the inner
parameter named `X` is `Bool`. Both upstream Agda and agx check it.
The native cases exercise signatures, telescopes, explicit level sharing,
and the unrelated-context diagnostic. The pinned standard library's
`Function.Consequences.Propositional` now checks. A targeted replay retained
all 185 previously accepted cases and checked that module for the first
time in the snapshot. The other 185 cases from the same blocker cluster
still report diagnostics. This replay does not measure the full corpus.
