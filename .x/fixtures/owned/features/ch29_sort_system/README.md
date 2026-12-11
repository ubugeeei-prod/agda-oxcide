# ch29: Sort system

Owned conformance cases for the Agda user manual page
[sort-system](../../../git/agda/doc/user-manual/language/sort-system.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 9 accept cases, agx accepts 2; of 6 reject cases, agx rejects 6.

- `ex01_set_hierarchy`: accept; agx rejects (not yet supported). `Set : Set₁ : Set₂ : …`; `Set` abbreviates `Set₀`, and `Set0`, `Set1` are ASCII spellings of the subscripted sorts.
- `ex02_large_list`: accept; agx accepts. A list of sets needs a list type in `Set₁`; its product lands in `Set`.
- `ex03_small_list_of_sets`: reject; agx rejects. A list type declared over small types cannot hold `Set`.
- `ex04_setomega_sorts`: accept; agx rejects (not yet supported). `Setωᵢ : Setωᵢ₊₁`, with ASCII spellings `Setω1`, and data types may be declared in `Setω`.
- `ex05_setomega_not_polymorphic`: reject; agx rejects. The `Setωᵢ` hierarchy has no universe polymorphism; `Setω i` is not a sort.
- `ex06_large_proposition`: accept; agx rejects (not yet supported). `Propω` hosts large inductive propositions whose constructors take fields at any finite level.
- `ex07_renamed_sort`: accept; agx rejects (not yet supported). Sorts are ordinary names in `Agda.Primitive` and can be renamed.
- `ex08_function_sorts`: accept; agx rejects (not yet supported). `funSort` computes the sort of a function type from its parts: into Prop is Prop, between Sets is the join, and anything into `Setω` is in `Setω`.
- `ex09_function_into_set_not_prop`: reject; agx rejects. A function from a proposition into a Set is a Set, not a Prop.
- `ex10_dependent_sorts`: accept; agx accepts. `piSort` gives `Setω` when the codomain's level depends on the bound variable, and `Set (l ⊔ l′)` otherwise.
- `ex11_dependent_sort_too_small`: reject; agx rejects. When the level depends on the bound variable, no finite `Set` fits.
- `ex12_level_universe_sort`: accept; agx rejects (not yet supported). With --level-universe, `Level : LevelUniv`, and `LevelUniv : Set₁`; a function from levels into `Set` lands in `Setω`.
- `ex13_level_universe_not_small`: reject; agx rejects. `funSort LevelUniv (Set a)` is `Setω`, so `Level → Set` is not `Set₁` once levels live in their own universe.
- `ex14_size_universe`: accept; agx rejects (not yet supported). With --sized-types, `Size` lives in the special sort `SizeUniv`.
- `ex15_unknown_sort`: reject; agx rejects. Without an annotation, the sort of `A` in `∀ {A} → A → A` stays an unsolved sort metavariable.
