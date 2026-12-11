# ch32: Without K

Owned conformance cases for the Agda user manual page
[without-k](../../../git/agda/doc/user-manual/language/without-k.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 10 accept cases, agx accepts 10; of 7 reject cases, agx rejects 4.

- `ex01_axiom_j`: accept; agx accepts. Matching `refl` on `x ≡ y` unifies two distinct variables, which --without-K allows: the J rule is definable.
- `ex02_based_j`: accept; agx accepts. Christine Paulin-Mohring's based J is also definable.
- `ex03_axiom_k`: reject; agx rejects. Matching `refl` on `x ≡ x` needs the deletion rule `x = x`, which --without-K forbids, so K is not definable.
- `ex04_axiom_k_default`: accept; agx accepts. Without the option (that is, with the default --with-K), K is definable.
- `ex05_uip`: reject; agx rejects. Uniqueness of identity proofs is K in disguise: after the first match, the second needs the deletion rule.
- `ex06_closed_equation_refl`: accept; agx accepts. A closed equation between constructors such as `true ≡ true` is solved by the constructor rule rather than deletion, so this match is allowed.
- `ex07_injectivity`: accept; agx accepts. Constructor injectivity and disjointness remain available without K.
- `ex08_k_flag_overrides`: accept; agx accepts. --with-K overrides an earlier --without-K, restoring K.
- `ex09_cubical_compatible`: reject; agx rejects. --cubical-compatible implies the --without-K restrictions.
- `ex10_k_helper`: accept; agx accepts. A module checked with K (the default) that proves UIP; the next case tries to import it.
- `ex11_k_helper_imported`: reject; agx accepts **(wrong acceptance)**. A --without-K module may only import --without-K modules, so K cannot be laundered in through an import.
- `ex12_k_user_imports_j`: accept; agx accepts. The other direction is fine: a module with K may import a --without-K module.
- `ex13_structural_descent`: reject; agx accepts **(wrong acceptance)**. Without K, structural descent counts only at data types.
- `ex14_guardedness`: reject; agx rejects. Without K, guardedness is only tracked when the result type is a data or record type; at the type `A` the corecursive call is not guarded.
- `ex15_small_equality`: accept; agx accepts. With K, an equality type whose index lives in `Set ℓ` may itself be declared in `Set`.
- `ex16_small_equality_rejected`: reject; agx accepts **(wrong acceptance)**. Without K, the types of all indices must fit in the sort of the data type, so the same definition is rejected.
- `ex17_large_equality`: accept; agx accepts. Declared at `Set ℓ`, the equality type is accepted without K.
