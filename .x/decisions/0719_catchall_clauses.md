# Attach CATCHALL to an individual function clause

A pragma between two clauses must keep the definition together for
coverage, termination and body checking. Link it during grouping and
preserve the original token for diagnostics. A repeated or dangling
pragma raises InvalidCatchallPragma. A pragma before the first clause
has no range for a redundancy warning in Agda 2.8.0.

Follow [Agda's coverage check](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Coverage.hs#L232-L246).
One inexact leaf suffices to justify the mark. Report UselessPragma
after compiling all branches. Unmarked clauses still report
CoverageNoExactSplit independently. Start postponed attempts with
fresh usage flags.

Seven small Bool definitions checked against Agda cover first, exact,
inexact, repeated, dangling and unreachable clauses. Native tests
also promote individual warnings to errors and reject incomplete
coverage and ill-typed right sides. Chapters 7 and 25 gain three
positive cases. The [control](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#catchall-clauses)
isolates this change before integrating the projection optimization.
