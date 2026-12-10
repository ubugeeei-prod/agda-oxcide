# 0187: Pass typed replies across the import boundary

An import reply contains a missing module, an owned source snapshot, or an
explicit refusal with its cause. A missing module permits the embedded
library lookup. A refused read or exhausted byte limit stops the check,
including when an embedded module with the same name exists.

The CLI supplies its bounded source reader and keeps the existing I/O and
resource diagnostics. The elaborator receives the loader only for the
duration of checking. It can unwind a refused import through its internal
recursive calls, and `Check` returns that refusal as a typed diagnostic.
Successful imports carry `Source.t` through both interfaces, which also
preserves the snapshot used for diagnostics.

The checker test exercises both refusal kinds with an embedded module name.
CLI tests cover import resolution, read failures, byte limits, and
publication order with one or several workers. The pinned standard library
`Data/Nat/Base.agda` produced the same output. In 36 alternating fresh
process pairs, the median candidate-minus-baseline time was −0.021 ms.
