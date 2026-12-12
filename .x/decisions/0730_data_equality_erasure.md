# Reduce equality erasure on data

Reuse the primitive signature check and embedded Equality.Erase source
from edbad89a. Embed TrustMe with its private postulate, display form and
import of Equality.Erase as shipped in Agda 2.8.0. The module options
remain distinct. Safe imports of TrustMe and safe without-K imports of
Equality.Erase fail the existing option checks.

[0664](0664_delay_equality_erasure_until_eta_contraction.md) records a
false acceptance from comparing quoted lambda bodies. Instead, compare
forced literals, bare rigid variables and matching constructors recursively.
Never shortcut a comparison by pointer identity. A lambda even inside a
constructor leaves the primitive stuck. Meta solutions can resume a
blocked comparison. Charge one step per pair, charge for text bytes,
and use the evaluator depth limit for nested data. No normal form tree
is built. This conservative subset can miss valid equalities involving
functions, type expressions or neutral applications. Extending it still
requires preserving Agda's eta contraction before reduction.

Examples 26 and 27 in chapter 19 now check. Examples 28 and 43 there and
example 19 in chapter 33 now fail for their intended reasons. Both Agda
2.8.0 and agx reject the boxed function variant of example 43. Core tests
exercise resumption under a constructor and step exhaustion. The colocated
model proves the outcomes given comparison evidence. It does not prove
that the implementation produces that evidence.

The pinned standard library checks Data.Nat.WithK, Data.Nat.DivMod.WithK,
Relation.Binary.PropositionalEquality.WithK,
Relation.Binary.PropositionalEquality.TrustMe and Data.String.Unsafe.
