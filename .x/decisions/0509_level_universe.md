# Check the dedicated level universe

Represent `LevelUniv` as a closed sort. `Level` inhabits that sort, whose
successor is `Set₁`. Reduction maps `LevelUniv` to `Set` when the current
module disables `--level-universe`. The elaborator sets this mode for each
file and restores the caller's mode after checking an import. The existing
coinfective check requires the option on imports of a module that enables
it, and the embedded builtin modules opt in as upstream does.
[Agda option and import rules](https://agda.readthedocs.io/en/v2.8.0/tools/command-line-options.html#cmdoption-level-universe)

For small sorts, `LevelUniv → LevelUniv` stays in `LevelUniv`. The other
small sorts cannot quantify into it, and quantifying over it into an ordinary
universe gives the corresponding omega. Data and record declarations cannot
introduce inhabitants of `LevelUniv`. Source checking and checking generated
types share the function-sort rule. With the mode enabled, an unannotated
binder's domain can be determined from its use in the codomain before its
sort is checked. Unresolved domains keep the usual `Set` constraint.
[Pinned Agda function-sort rules](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Substitute.hs#L1635)

The feature cases now accept three examples and reject two for the expected
sort errors. Four upstream rejection fixtures cover small functions into
`LevelUniv`, data in `LevelUniv`, and equating it with `Set`. The option tests
also cover inferred level binders, builtin imports, and imports in both
directions between modules with different settings.

Against `12eaa8d4`, both development builds type-check the same 855 of 1,187
standard-library modules and the same one of 1,091 Cubical modules. In both
standard-library runs, 24 of the successful checks emit warnings. The
collector labels these as process failures, so this comparison uses exit
codes. Of the other diagnostics in these two fixtures, only a generated
metavariable number changed. Four of the 36 pinned primitive sources now check:
`Agda.Builtin.Equality`, `Maybe`, `Sigma`, and `Strict`. Agda 2.8.0 also
checks the same files from its installed primitive library.

On Darwin arm64 using the pinned OxCaml, both builds check 2,099 definitions
in `Data.Nat.Properties`. The median over eleven alternating process pairs
was 2,913.1 million retired instructions before and 2,910.8 million after.
Median peak RSS rounded to 85.2 MiB in both builds.
[Raw samples](../bench/history/2026_12_11_level_universe/nat_properties_samples.csv)
