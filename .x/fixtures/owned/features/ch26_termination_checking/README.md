# ch26: Termination checking

Owned conformance cases for the Agda user manual page
[termination-checking](../../../git/agda/doc/user-manual/language/termination-checking.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 11 accept cases, agx accepts 6; of 13 reject cases, agx rejects 13.

- `ex01_one_step_smaller`: accept; agx accepts. Each recursive call removes exactly one constructor from an argument.
- `ex02_self_call_false_proof`: reject; agx rejects. The simplest false proof: a definition that calls itself on the same argument would inhabit every type, including ⊥.
- `ex03_growing_argument`: reject; agx rejects. A recursive call on a larger argument is not structural recursion.
- `ex04_structural_subterm`: accept; agx accepts. A recursive call may use any strict subterm of the matched argument, not only the immediate one.
- `ex05_lexicographic`: accept; agx accepts. Arguments may decrease lexicographically: either the first decreases, or it stays the same and the second decreases.
- `ex06_swapped_arguments`: reject; agx rejects. Swapping the arguments in the call makes neither argument decrease along the call cycle.
- `ex07_non_structural_argument`: reject; agx rejects. The argument of the call is computed by a function; the checker does not look through `pred`, even though it does decrease here.
- `ex08_cycle_decreases`: accept; agx accepts. Calls between mutually defined functions are combined; here the argument decreases on every round trip.
- `ex09_cycle_loops`: reject; agx rejects. A cycle through two definitions that never decreases is rejected.
- `ex10_higher_order_argument`: accept; agx accepts. Applying a function argument taken from a constructor counts as a structurally smaller call (infinitely branching trees).
- `ex11_terminating_pragma`: accept; agx rejects (not yet supported). TERMINATING switches the check off and trusts the definition, before the signature or before the first clause.
- `ex12_terminating_blocks`: accept; agx rejects (not yet supported). TERMINATING may precede an old-style mutual block, sit inside it, or precede any definition in a new-style mutual block.
- `ex13_terminating_under_safe`: reject; agx rejects. TERMINATING would let `loop : ⊥` through, so --safe forbids it.
- `ex14_non_terminating_pragma`: accept; agx rejects (not yet supported). NON_TERMINATING accepts the definition without the check, but the definition does not reduce during type checking.
- `ex15_non_terminating_no_unfold`: reject; agx rejects. A NON_TERMINATING definition does not unfold, so even its first clause does not hold definitionally.
- `ex16_terminating_unfolds`: accept; agx rejects (not yet supported). In contrast, a TERMINATING definition is trusted and unfolds.
- `ex17_non_terminating_under_safe`: reject; agx rejects. NON_TERMINATING is also forbidden under --safe.
- `ex18_depth_two`: accept; agx rejects (not yet supported). With depth 2, the checker sees that `f → g` decreases by two and `g → f` increases by one, so the cycle decreases.
- `ex19_depth_default`: reject; agx rejects. At the default depth 1, the same pair is rejected: the increase in `g → f` is not bounded.
- `ex20_local_helper_loop`: reject; agx rejects. A call through a local `where` helper is checked like any other call.
- `ex21_lambda_loop`: reject; agx rejects. Hiding the recursive call under a lambda does not help.
- `ex22_type_level_loop`: reject; agx rejects. Type-level definitions are checked too; a looping type family would let type checking itself diverge.
- `ex23_recursion_under_withclause`: accept; agx accepts. Recursion inside a with-clause is checked against the original patterns.
- `ex24_withclause_loop`: reject; agx rejects. A with-clause that recurses on the original, unsplit argument loops.
