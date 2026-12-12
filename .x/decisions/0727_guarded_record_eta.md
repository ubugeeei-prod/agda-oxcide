# Decide automatic record eta from the positivity graph

The syntactic occurrence test misses mutual recursion and treats a
recursive position under List like an immediate self reference. Use
the loop computed by the [positivity check](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Positivity.hs#L175-L195)
when closing the group. An unused or guarded occurrence permits
automatic eta. An unguarded loop disables automatic eta and requires
the pattern directive for a constructor split. Preserve explicit
directives and the separate coinductive rule.

This corrects the interpretation of the Maybe example in decision
0437. Maybe guards the recursion. Two records referring directly to
each other have no such guard. Agda rejects the old WrapA/WrapB test
at the pattern. With explicit eta, it rejects the recursive calls at
termination checking. Keep both failures under test.

Pinned Agda 2.8.0 and agx agree on 32 probes (17 accepted, 15 rejected),
including a previously accepted invalid eta proof for mutually recursive
records. Chapter 9's finite tree and its recursive map now check.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#guarded-record-eta)
