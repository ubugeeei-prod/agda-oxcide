# 0117: measure scoped metavariable resolution separately

The existing 128-definition source workload mixes parsing, scope handling,
termination analysis, and dependent checking. Add solver workloads at 8, 32,
128, and 512 variables to expose the cost of inverting a substitution and
renaming a solution. Each operation starts from a fresh store and validates the
complete installed lambda body, not only a solved flag. Input snapshots and
expected bodies are prepared outside the timed region.

The opaque global has a telescope of universe-valued parameters. These are
isolated core measurements, not a package compatibility or upstream timing
comparison. A second source-level workload checks a 32-variable telescope and
infers an implicit argument. Existing stage, edit, and primitive workloads remain
in the suite, so a local improvement cannot silently replace slower results.

The safe colocated model proves the context size and batch checksum. It does
not model time or allocation. Compare prebuilt release binaries with matching
inputs and retain raw samples before making a performance claim.
