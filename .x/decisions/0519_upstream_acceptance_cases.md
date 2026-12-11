# Check unchanged upstream success cases in native verification

Add an inventory of unchanged modules from the pinned Agda checkout's
`test/Succeed` directory. The package corpus and owned language-reference
cases already supply compatibility evidence. These upstream regression
modules also exercise combinations of language features and imports through
the same command used for a regular project.

The success and rejection inventories share path validation, dependency
declarations, incremental Dune rule generation, and the private Agda
fixture setup. Each accepted case gets the `test/Succeed` and `test/`
include roots. agx must exit successfully and report that it checked the
selected module. The acceptance runner permits warnings. Pinned Agda must
exit successfully. The default native checks and `./x oracle` cover the
inventory, and `./x oracle --upstream-accepted` selects it alone.

The initial 50 cases pass on both checkers, with 21 declaring supporting
modules. They cover arithmetic, universes, imports, reflection names,
instance search, irrelevant arguments, copatterns, guardedness, and
dependent matching and rewriting. `Parity.agda`, `ByeByeSet.agda`, and
`RenameSetToMixfix.agda` turn previously verified compatibility fixes into
regular tests against the original sources. `WarningOnImport.agda` and
`WarningOnUsage2.agda` exercise successful runs that report warnings.

All 58 cases in the shared rejection runner still pass. Both acceptance
checks fail when run against a deliberately ill-typed module in a scratch
inventory.
