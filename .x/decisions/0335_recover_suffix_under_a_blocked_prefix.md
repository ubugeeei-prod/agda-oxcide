# 0335 Recover a suffix under a blocked prefix

During a recursive definition, projections out of a recursive witness can
remain opaque until the definition is installed. For `∈-∃++`, the two sides
of a postponed equality use the same such projection as the prefix of an
append. The unknown suffix is visible in the type of the pointwise proof.

When two applications of the same checked function wait on the same missing
definition and their fixed arguments agree, inspect the function's behavior
at the fixed parameters. Recognize an ordinary unindexed inductive datatype
in `Set` with an empty constructor and a relevant two-field constructor.
Require the function to return the suffix on the empty prefix. On a cons
with fresh rigid head and tail, it must copy the head and call itself on the
tail with the original suffix and parameters. The two reductions use the
normal evaluation step and depth limits.

These equations let induction on the fixed prefix determine equality of
the suffixes. Try that equality with rollback. The original equality stays
in the normal retry loop. A function that discards the suffix or changes
its position in a recursive call fails the check.

The colocated safe Agda lemma proves cancellation for the list equations.
Agda 2.8.0 and the native tests agree on the recursive witness and its
ignored- and swapped-suffix variants. The pinned standard library advances
from `Data.List.Membership.Setoid.Properties:235:17` to the dependent `Any`
comparison at 248:15.

The [compatibility replay and performance samples](../bench/history/2026_12_11_blocked_list_prefix/README.md)
record the affected roots, first diagnostics, and costs on accepted controls.

[Agda 2.8.0 let binding record patterns](https://agda.readthedocs.io/en/v2.8.0/language/let-and-where.html#let-binding-record-patterns)
