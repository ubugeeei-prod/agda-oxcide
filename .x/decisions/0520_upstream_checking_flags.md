# Run upstream regressions with their checking flags

The fixture drivers now read an adjacent upstream `.flags` file and preserve
the original source bytes. Generated Dune rules declare the file as an
input. The parser understands `--safe` and the two settings for Agda's
double-check pass. The oracle enables double-checking by default, following
the pinned upstream success and failure drivers. The native runner passes
`--safe` when requested and runs its normal type-checking pass.
[Pinned Agda success driver](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/test/Succeed/Tests.hs#L135)

`agx check --safe` starts every module with the existing safe pragma option
enabled. Command-line safety is retained when checking an import and when
restoring an import snapshot. The sequential and concurrent import caches
are created for one checking mode. Native CLI tests cover an unmarked
dependency that checks in safe mode, an imported postulate that fails, and
an unsafe options pragma in the main file. Pinned Agda 2.8.0 agrees on the
import behavior.
[Safe Agda](https://agda.readthedocs.io/en/v2.8.0/language/safe-agda.html)

The expanded suites contain 53 accepted cases and 66 rejected cases. Both
checkers agree on all 119 outcomes. The 11 new cases include pragma errors
that require command-line safe mode. The native and upstream checks fail if
the required `--safe` sidecar is removed from `Issue1614a.agda`. A backend
option fails flag parsing. The colocated Agda model describes the option fold
and proves that both invocations receive the same safety setting.
