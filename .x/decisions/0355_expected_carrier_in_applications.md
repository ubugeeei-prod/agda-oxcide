# Expected carriers in dependent applications

`Data.Char.Properties` applies a polymorphic antisymmetry lemma to
equality, reflexivity, and a proof about natural numbers. Its expected
type fixes the relation to the character order. The Nat proof still
applies because the character order compares character codes. Checking
that proof before using the expected type made the carrier become Nat.
[Pinned standard-library use](../fixtures/git/standard_library/src/Data/Char/Properties.agda)

When an explicit function is expected and a provided type or type family
is needed by the result, check that operand and resume application
planning. If the resulting first explicit domain and the expected one
share a rigid datatype head, compare those domains before checking the
remaining operands. This determines the carrier from the expected
application of the datatype. The existing comparison still checks the
whole result after its eager operands.

Agda 2.8 considers the target again as it works through arguments and
recognizes explicit function types as rigid. The narrower rule in agx
uses the shared datatype domain and leaves the codomain to the existing
operand schedule. Comparing the entire function type early rejected an
existing case involving composition with a pattern lambda.
[Pinned Agda application checking](../fixtures/git/agda/src/full/Agda/TypeChecking/Rules/Application.hs)

The colocated Agda witness equates a use of the inferred character
carrier with its explicit specialization. The native case also rejects
an explicit Nat carrier at the same Char target. Agda 2.8 agrees on the
positive and negative sources under `--safe --without-K`. Three of the
13 previously blocked standard-library roots now check, and every other
root reaches a later feature.
[Fixture replay and checker controls](../bench/history/2026_12_11_char_order/README.md)
