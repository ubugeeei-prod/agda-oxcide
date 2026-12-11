# Disable universe polymorphism per module

Honor `--no-universe-polymorphism` when elaborating sorts. The checker rejects
an explicit level argument such as `Set lzero` at the resolved sort head,
including aliases imported by renaming. Bare sorts and fixed suffixes such
as `Set₁` keep their existing meaning. Fresh metavariables for inferred
universe levels have an empty context in this mode. Term metavariables keep
their ordinary context.
[Pinned Agda sort applications](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Rules/Application.hs#L1598)
[Pinned Agda sort metavariables](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/MetaVars.hs#L178)

The existing coinfective check requires imports of a monomorphic module to
declare the option. `Agda.Primitive` is exempt. The embedded `Bool`, `Nat`,
`Unit`, `Char`, and `Word` modules declare it as their upstream sources do.
Re-enabling polymorphism in a subsequent pragma affects the current module.
[Agda option consistency rules](https://agda.readthedocs.io/en/v2.8.0/tools/command-line-options.html#checking-options-for-consistency)

The native tests cover fixed levels, explicit and renamed sort applications,
the option override, and both directions of imports between differently
configured modules. Agda 2.8.0 agrees on the fixed-level, sort application,
and import cases. The upstream rejection suite includes
`NeedOptionUniversePolymorphism.agda`.

Both builds accept the same four of the 36 unchanged primitive sources.
Eighteen sources advance past the option. Seventeen reach a safe-mode
`COMPILE` pragma in a builtin module, and `Agda.Builtin.Size` reaches the
unsupported `SIZEUNIV` builtin.

All 1,187 standard-library modules give identical CLI results before and after
the change, including 874 acceptances and 313 rejections.

Against `2e5b3061`, both development builds check 2,099 definitions in the
pinned `Data.Nat.Properties` on Darwin arm64. Across eleven alternating
pairs, median retired instructions are 2,943.1 million and 2,944.7 million.
Median peak RSS rounds to 86.3 MiB in both builds.
[Raw samples](../bench/history/2026_12_11_universe_monomorphism/nat_properties_samples.csv)
