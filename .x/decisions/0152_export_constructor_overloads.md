# Retain public constructor overloads across imports

Merge declarations with the same constructor spelling in the visible scope
and in the export scope. Each merge uses its own preceding binding. A
private constructor or a constructor visible through a private opening
stays in the visible scope. A public opening contributes to the exported
overload set. When both scopes have the same preceding entry, share the
merged entry and constructor list.

Qualified lookup, import `using`, and renaming preserve all the constructors
under the selected spelling. The expected datatype still selects the
constructor. Native tests and independent Agda probes check import aliases,
public openings, and rejection of private and privately opened candidates.

The pinned `Algebra.Definitions.RawMagma` defines both divisibility records
with the constructor spelling `_,_`. Preserving both public constructors
lets `Data.Nat.Base` check `s<″s⁻¹` at 380:1. The unchanged fixture now
reports `repeated pattern variable: m` at 417:15, in the with-clause
`... | less m k = less (suc m) k` after
`compare (suc m) (suc n) with compare m n`.

Reproduce from the fixture checkout with
`agx check --diagnostics compact --include .x/fixtures/git/standard_library/src .x/fixtures/git/standard_library/src/Data/Nat/Base.agda`.
