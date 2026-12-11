# Match grouped upstream constraint diagnostics

Agda 2.8.0 can emit an unlocated `UnsolvedConstraints` diagnostic before a
located `UnsolvedMetaVariables` diagnostic. The rejection inventory accepts
an ordered, comma-separated list of error codes for this form. Require each
leading unlocated header in order, then require the next error to carry the
final code and name the selected source. Existing single-code rows retain
their source check.

An agx diagnostic expectation can begin with `@line:column:`. The native
runner then checks the position as well as the source file, diagnostic stage,
and reason. This is useful when several holes could produce the same
diagnostic text.

The 21 new cases cover blocked inference, frozen metavariables, pruning,
and higher-order and irrelevant arguments. Each case was checked on both
checkers, and its expected native position appears in Agda's reported
locations for unsolved metavariables. The upstream rejection suite now has
87 rows.

Verifier tests reject a wrong summary, a missing located error, and a
matching error code reported in a different file. A scratch check of
`FrozenMVar.agda` passes with the expected position and fails with a changed
column. The pinned fixture files remain unchanged.
