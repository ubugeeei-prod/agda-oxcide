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
