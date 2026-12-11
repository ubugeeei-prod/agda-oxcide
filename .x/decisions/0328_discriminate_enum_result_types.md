# 0328 Discriminate enum inputs by their result type

An equation blocked on a small enumeration can identify its input before all
arguments of the result type are known. Evaluate the family at each nullary
constructor within the existing limit of 16. A head comparison can select
one input when every result has a checked datatype at its head and exactly
one of those heads matches the expected datatype.

If there is no unique matching head, the existing conversion probes can
still identify an input by comparing their full results. These probes roll
back all tentative assignments. The head comparison assigns only the enum
input. The full postponed equation stays in the ordinary retry loop, where
its arguments must still agree before the declaration can succeed.

In `Data.List.Relation.Unary.Any.Properties`, seven relatedness cases return
types other than `Inverse`. The eighth case returns `Inverse` with arguments
that still need inference. Its unique head determines `bijection` for the
locally opened reasoning module. The fixture advances from the unresolved
argument at 690:3 to a universe level comparison at 710:50.

The safe Agda example checks both inferred enum inputs and their explicit
counterparts. The executable cases also cover ambiguous equal heads, an
unresolved alternative, an impossible residual equality, and rollback of
parameter assignments made during a failed probe.

The [compatibility replay and performance samples](../bench/history/2026_12_11_enum_result_types/README.md)
record the changed first diagnostic and the cost on accepted controls.

[Agda 2.8.0 constructor-headed inversion](https://hackage-content.haskell.org/package/Agda-2.8.0/docs/Agda-TypeChecking-Injectivity.html)
