# Word64 conversion injectivity

The embedded `Agda.Builtin.Word.Properties` module declares
`primWord64ToNatInjective` with the dependent signature from pinned Agda.
The checker records the genuine Word64-to-Nat primitive when its signature
is validated. Admission uses that registered conversion with the active
type bindings and checks the ordinary identity type and reflexivity
constructor. The same identity validation serves the strictness lemma.
[Agda 2.8 machine words](https://agda.readthedocs.io/en/v2.8.0/language/built-ins.html#machine-words)
· [Pinned primitive reduction](../fixtures/git/agda/src/full/Agda/TypeChecking/Primitive.hs)

Saturated application charges a reduction step and forces the equality
evidence. Reflexivity produces reflexivity at the word type. Neutral
evidence retains its blocker, and solving an evidence metavariable
allows reduction to resume. The conversion primitives keep their Nat
bounds and overflow checks.

The colocated Agda model checks reduction with a polymorphic word and
reflexivity evidence. The native tests exercise pending evidence, a
renamed conversion, forged signatures and identity types, and rejection
of unresolved goals. Agda 2.8 also accepted the reflexivity witness and
rejected the corresponding neutral-proof equation under `--without-K`.
[Fixture replay and checker controls](../bench/history/2026_12_11_word64_properties/README.md)
