# Check simultaneous inline with patterns

Keep the written pattern, arrow token and scrutinee in concrete syntax.
Recognize the two arrow spellings only at the top of a with item. Group
adjacent inline items in one abstraction. All scrutinees are elaborated
before any inline pattern binds a name.

Use the ordinary with telescope and coverage checker to compile a single
clause. Carry over the enclosing bindings. Inline patterns are consumed by
that clause, so they do not become exposed patterns for ordinary with
clauses. A second scrutinee can carry equality evidence that rules out an
omitted constructor of the first.

The executable cases cover coverage, scope, both arrow spellings and
concrete token spans. The safe Agda example proves agreement with an
equivalent ordinary with clause and checks constructor-field extraction.
Both Agda 2.8.0 and agx check the colocated examples.

The unmodified standard library prefix through line 89 of
`Relation/Nullary/Decidable.agda` checks all 76 definitions. The full
module and the Agda Categories core now reach line 91, where conversion
must compare functions returning a record with an irrelevant field.
Mixed inline and ordinary items, separately written inline stages, and
where blocks on inline clauses remain open.

- [Pinned Agda language manual](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/doc/user-manual/language/with-abstraction.lagda.rst#irrefutable-with)
- [Paired parser and checker benchmarks](../bench/history/2026_12_10_inline_with/README.md)
