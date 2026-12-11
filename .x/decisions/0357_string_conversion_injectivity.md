# String and character-list conversion injectivity

The embedded `Agda.Builtin.String.Properties` declares both conversion
proofs with their Agda 2.8 signatures. The String-to-List and
List-to-String operations each have a separate checked binding. Admission
reconstructs `List Char` from the active builtin types and validates
the list constructors, the source and target of the conversion, and the
standard identity and reflexivity shape.
[Agda 2.8 strings](https://agda.readthedocs.io/en/v2.8.0/language/built-ins.html#strings)
· [Pinned primitive reduction](../fixtures/git/agda/src/full/Agda/TypeChecking/Primitive.hs)

Both proofs reuse the evaluator used by Word64 and Char. It consumes
reflexivity evidence and preserves the blocker for neutral evidence.
The Unicode conversions and their resource bounds are shared with the
ordinary String primitives.

The colocated Agda specification checks both directions with arbitrary
inputs and reflexivity, plus Unicode round trips. Agda 2.8 and agx reject
both neutral-proof equations. The executable tests cover renaming, a
forged conversion beside a genuine conversion in the opposite
direction, a malformed signature, solved blockers, and the HIR dump.

Two of the five affected standard-library roots now check. The remaining
three reach the missing reflection module.
[Fixture replay and checker controls](../bench/history/2026_12_11_string_properties/README.md)
