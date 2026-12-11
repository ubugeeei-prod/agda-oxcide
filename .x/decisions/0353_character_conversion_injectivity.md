# Character conversion injectivity

The embedded `Agda.Builtin.Char.Properties` declares
`primCharToNatInjective` with its pinned Agda signature. Primitive
admission requires the genuine character-to-Nat operation, its
conversion type under the active CHAR and NATURAL bindings, and the
standard identity and reflexivity shape. Word64 uses the same admission
procedure with its own operation and bindings.
[Agda 2.8 characters](https://agda.readthedocs.io/en/v2.8.0/language/built-ins.html#characters)
· [Pinned primitive reduction](../fixtures/git/agda/src/full/Agda/TypeChecking/Primitive.hs)

Both proofs use one evaluator. Saturated calls charge a step and force
only the proof, building the registered reflexivity witness when the
evidence is reflexivity. Neutral evidence stays stuck. Solving a
blocking metavariable makes the application eligible for reduction.

The colocated specification checks the character code of a Unicode
literal and reflexivity with an arbitrary character. Pinned Agda 2.8 and
agx accept these witnesses and reject the equation for neutral
evidence under `--without-K`. Executable tests cover the registered
conversion under renaming, a forged conversion alongside a genuine
Word64 conversion, wrong signatures, an unrelated constructor, a solved
blocker, and the checked HIR spelling.

The standard-library replay reaches order inference in
`Data.Char.Properties` in each of the 13 affected roots. The next
rejection is at its `≤-antisym` definition, where implicit inference
selects a Nat carrier under a Char-typed expectation.
[Fixture replay and checker controls](../bench/history/2026_12_11_char_properties/README.md)
