# Irrelevant evidence in elaboration

## Equality of constructor applications

[0757](0757_constructor_witnesses.md) drops an equation between two
irrelevant fields and retains the relevant payload equation. Model
the constructor in `IrrelevantField` in `elab/indices.agda` with an
arbitrary payload type and a witness type depending on the payload.

`project-lift` and `lift-project` show that moving between equalities
of packed values and equalities of their payloads preserves the
original proofs in both directions. This uses no uniqueness of identity
proofs for the payload type. `WitnessCounterexample.no-recovery` rules
out recovering equality of arbitrary witnesses by choosing different
booleans at the same payload.

Agda 2.8.0 and agx check these results under `--safe --without-K`. They
concern the equality rule. Finding a witness during elaboration remains
a separate obligation.

## Field positions

[0759](0759_irrelevant_field_positions.md) places an erased field next
to a payload and a forced index. `FieldPositions` in `elab/indices.agda`
numbers the slots in solver input order. A pair of erased operands takes
one slot. A convertible pair is kept unless its slot is certified.
Other pairs stay pending even at a certified slot.

`preserved` and `complete` prove that old equations and every required
slot survive. `source` accounts for every output slot by one of those
origins. `order` proves that the selected slots are prepended in reverse
order with the previous suffix intact. `MixedFields` checks both the
convertible and unresolved index at the offset from 0759.

Agda 2.8.0 and agx check arbitrary masks and starting positions. The
classification of operand pairs, mask certification and conversion
are inputs to these proofs.
