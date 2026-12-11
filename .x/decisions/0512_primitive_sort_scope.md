# Resolve builtin sort names through the module scope

Set up the implicit `Agda.Primitive` import after reading each source file's
options. The full module is available through its qualified name and the open
brings in `Set` and, when two-level mode is active, `SSet`.
`--no-import-sorts` skips that import. An explicit import can then expose a
different spelling for a primitive sort or leave its name available for a
declaration.
[Agda's implicit import option](https://agda.readthedocs.io/en/v2.8.0/tools/command-line-options.html#cmdoption-no-import-sorts)

Resolve an ASCII or subscript number on the last identifier part by looking
up the base name in the same scope. This handles a qualified name, a renamed
sort, a mixfix spelling, and the `Setω` hierarchy. An exact local binder
takes precedence. An exact declaration and a suffixed sort in the same scope
are ambiguous. The checker also rejects a new declaration whose name is
already a sort or a suffixed sort. It rejects numeric levels above 1,000,000
before constructing a chain of level successors.
[Pinned Agda name resolution](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/Syntax/Scope/Monad.hs#L380)

Agda 2.8.0 and agx agree on 19 probes for accepted and rejected scope cases,
including the original upstream `ByeByeSet.agda` and
`RenameSetToMixfix.agda`. The owned Built-ins, Universe Levels, and Sort
System chapters gain five acceptances across explicit sort imports, the
finite ASCII hierarchy, the indexed `Setω` hierarchy, and renamed sort
suffixes. An unimported `Set` is now rejected at its use with a scope error.
Pinned Agda confirms the expected outcome of all 80 cases in those chapters.

Both builds produce identical CLI results across the 1,187 standard-library
modules, with 874 acceptances, 313 rejections, and no incomplete checks.

Against `a2d3cf8f`, both development builds check 2,099 definitions in
`Data.Nat.Properties`. Across eleven alternating pairs on Darwin arm64,
median retired instructions were 2,951.5 million before and 2,957.0 million
after. Median peak RSS was 86.4 MiB before and 86.7 MiB after.
[Raw samples](../bench/history/2026_12_11_sort_scope/nat_properties_samples.csv)
