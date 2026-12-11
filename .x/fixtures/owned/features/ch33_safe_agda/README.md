# ch33: Safe Agda

Owned conformance cases for the Agda user manual page
[safe-agda](../../../git/agda/doc/user-manual/language/safe-agda.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 4 accept cases, agx accepts 4; of 25 reject cases, agx rejects 21.

- `ex01_checked_features_only`: accept; agx accepts. A module that uses only checked features is accepted under --safe.
- `ex02_axioms`: reject; agx rejects. A postulate can assume any axiom, including ⊥, so --safe forbids postulates.
- `ex03_unsolved_metas`: reject; agx rejects. --allow-unsolved-metas would accept unfinished proofs.
- `ex04_incomplete_matches`: reject; agx rejects. --allow-incomplete-matches would allow ⊥ through a partial function.
- `ex05_no_positivity_flag`: reject; agx rejects. --no-positivity-check would admit non-strictly-positive types.
- `ex06_no_termination_flag`: reject; agx rejects. --no-termination-check would give loops any type.
- `ex07_typeintype`: reject; agx rejects. --type-in-type makes Set : Set, enabling the Girard–Hurkens paradox.
- `ex08_omegainomega`: reject; agx rejects. --omega-in-omega collapses the hierarchy above Setω.
- `ex09_no_universe_check`: reject; agx rejects. The NO_UNIVERSE_CHECK pragma would let a large type live in Set.
- `ex10_injective_pragma`: reject; agx rejects. INJECTIVE can declare a non-injective function injective, which proves ⊥.
- `ex11_eta_pragma`: reject; agx rejects. ETA can force eta-equality on an unguarded recursive record, which can make Agda loop.
- `ex12_injective_type_ctors`: reject; agx rejects. --injective-type-constructors together with excluded middle is inconsistent.
- `ex13_sized_types`: reject; agx accepts **(wrong acceptance)**. --sized-types lacks checks that rule out inconsistent uses of sizes.
- `ex14_experimental_irrelevance`: reject; agx rejects. --experimental-irrelevance enables potentially unsound irrelevance features.
- `ex15_irrelevant_projections`: reject; agx rejects. --irrelevant-projections allows projecting irrelevant record fields.
- `ex16_rewriting`: reject; agx rejects. --rewriting turns any equation into a definitional one.
- `ex17_cubical_compatible_k`: reject; agx accepts **(wrong acceptance)**. Cubical constructions prove univalence, which refutes K.
- `ex18_without_k_flat_split`: reject; agx rejects. --flat-split is not safe together with --without-K.
- `ex19_erase_equality`: reject; agx rejects. With --without-K, primEraseEquality would derive the K axiom.
- `ex20_allow_exec`: reject; agx rejects. --allow-exec allows system calls during type checking.
- `ex21_no_load_primitives`: reject; agx rejects. --no-load-primitives lets the user bind sort and level primitives.
- `ex22_cumulativity`: reject; agx rejects. --cumulativity is unsafe due to its heuristic for solving levels.
- `ex23_large_indices_without_k`: reject; agx rejects. --large-indices with --without-K is known to be inconsistent.
- `ex24_large_indices_forced`: reject; agx rejects. --large-indices with --forced-argument-recursion is known to be inconsistent.
- `ex25_compile_pragma`: reject; agx accepts **(wrong acceptance)**. COMPILE pragmas can change the meaning of code during compilation.
- `ex26_unsafe_helper`: accept; agx accepts. An ordinary module without --safe; it uses a postulate.
- `ex27_safe_imports_unsafe`: reject; agx accepts **(wrong acceptance)**. --safe is coinfective: a safe module may only import modules that are also declared safe.
- `ex28_safe_imports_safe`: accept; agx accepts. Importing a module that is itself declared --safe is fine.
- `ex29_unsafe_imports_unsafe`: accept; agx accepts. Without --safe, nothing restricts imports, and postulates are allowed.
