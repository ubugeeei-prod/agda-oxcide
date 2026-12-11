# ch30: Cumulativity

Owned conformance cases for the Agda user manual page
[cumulativity](../../../git/agda/doc/user-manual/language/cumulativity.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 5 accept cases, agx accepts 1; of 4 reject cases, agx rejects 4.

- `ex01_subtyping`: accept; agx rejects (not yet supported). With --cumulativity, `Set i =< Set j` whenever `i =< j`: `Nat` also has type `Set₁` and `Set i` for every `i`.
- `ex02_no_subtyping_by_default`: reject; agx rejects. Without the option, `Nat : Set` does not also have type `Set₁`.
- `ex03_lift_identity`: accept; agx rejects (not yet supported). Lifting to a higher universe is the identity function.
- `ex04_no_lowering`: reject; agx rejects. Subtyping goes only upward: a type in `Set₁` is not in `Set`.
- `ex05_nary_without`: accept; agx accepts. Without cumulativity, the level of an N-ary function type must be computed by recursion on N.
- `ex06_nary_cumulative`: accept; agx rejects (not yet supported). With cumulativity, the N-ary function type can always use the highest level, `ℓ₁ ⊔ ℓ₂`.
- `ex07_nary_without_flag`: reject; agx rejects. The simple N-ary definition needs cumulativity: for `zero`, `B : Set ℓ₂` is not in `Set (ℓ₁ ⊔ ℓ₂)`.
- `ex08_no_subtyping_under_formers`: reject; agx rejects. Subtyping holds only between universes, not under type formers: `List Set` is not a `List Set₁`.
- `ex09_level_metas_upward`: accept; agx rejects (not yet supported). A level metavariable bounded only from below is instantiated to the join of its lower bounds at the end of the signature.
