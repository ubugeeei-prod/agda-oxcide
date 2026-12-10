# Prune unused arguments beside rigid applications

After ordinary pattern assignment fails, let pruning inspect arguments whose
heads are rigid variables, including applications of those variables. Drop a
slot only when its head is absent from the right-hand side. A constructor,
blocked term, metavariable, or other potentially matchable argument prevents
pruning. An elimination of the metavariable itself also prevents pruning.
Keep the resulting equation in the ordinary constraint worklist.

In the standard library's right-inverse bundle, one equation has a repeated
variable and another applies the inverse to a rigid application of `to`.
The latter equation excludes the redundant slot. The former then determines
the inverse by pattern unification. There is no need to choose between two
occurrences of the repeated variable.

Collect candidate heads in a local OxCaml list with the outermost argument
first, so the pruning pass needs no heap list reversal. Charge inspection
and membership probes against the typing budget. Ordinary pattern assignment
still runs first.

The new native cases cover a rigid application, a constructor and an
unresolved argument. The original Agda example checks under Agda 2.8.0 with
`--safe --without-K` and under agx. The previous agx revision reports an
unsolved argument at that example.

Standard library v2.4 `Function/Bundles.agda` checks 1,021 definitions.
A targeted replay of 790 corpus entries preserved all 189 previously
accepted outcomes and accepted 18 more standard library modules. The Agda
Categories `Categories/Category/Core.agda` entrypoint now reaches the
unresolved pattern type in `Relation/Nullary/Decidable.agda`.
The [paired native measurements](../bench/history/2026_12_10_neutral_pruning/README.md)
record timing, allocation and workload checksums.
