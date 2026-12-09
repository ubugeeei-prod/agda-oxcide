# 0071: A source accepted here must be accepted by upstream

## Decision

Where agx accepted a source that upstream Agda 2.8.0 rejects, agx now rejects
it. Each item was found by a module case and confirmed with upstream:

1. A `data` or `record` signature with no definition in its block is a missing
   definition.
2. A second full signature for a declared datatype or record is a duplicate.
3. Outside `let`, a definition cannot take the name of a variable bound around
   it (a pattern variable owning the `where` block, a module parameter), also
   inside nested modules and keyword blocks.
4. Termination checking does not reduce call arguments (see 0068).
5. `Prop` is not in scope: it needs `--prop`, which is unsupported. `Setω` is
   in scope only through `Agda.Primitive`.
6. `--level-universe`, `--no-universe-polymorphism`, `--no-import-sorts`, and
   options that turn warnings into errors are refused, because each makes
   upstream reject sources that agx would still accept.
7. A `BUILTIN` for natural-number arithmetic or comparison is refused unless
   the function has the builtin's type and satisfies its defining equations on
   open terms. `NATURAL` requires the successor to take the datatype itself;
   `BOOL` two constant constructors; `TRUE` and `FALSE` distinct constructors
   of it.

Where agx rejected a source that upstream accepts, and the fix was contained:

8. A `mutual` block declares every signature before any body.
9. A function's clauses may solve metavariables left open by its signature.
10. A type that is still a metavariable is refined to a function type in the
    metavariable's own scope; if it does not become one, elaboration reports
    an unsolved metavariable instead of exhausting its step budget.
11. An underscore whose type is unknown stays linked to that type.

## Rationale

The project never reports unchecked or unsupported input as success. For a
processor of an existing language that includes sources the reference
implementation rejects: accepting them makes "checked by agx" weaker than
"checked by Agda" in ways a user cannot see.

Item 7 was unsound rather than merely lenient. The kernel computes a bound
function on literals by machine arithmetic and on other arguments by its
clauses. Binding `NATPLUS` to a function that returns zero made `bad 1 1 ≡ 2`
and `bad 1 1 ≡ 0` both hold by `refl`. The defining equations cover every
constructor form and recurse structurally, so a function that satisfies them
agrees with the builtin on all numerals. The embedded builtin modules pass the
same check on every load.

Item 6 required removing `--level-universe` from the embedded builtin modules,
which this repository authors.

## Evidence

Every item has a named case with the asserted reason in the module test that
owns it (`datatypes`, `records`, `declarations`, `termination`, `heads`,
`pragmas`, `metas`). The probe sources were run through upstream Agda 2.8.0
and agx side by side; outcomes agree on all of them after the change. All
specifications and owned fixtures still check.

## Open questions

- Unit-like eta between two neutral values is rejected; upstream accepts it.
  Conversion is untyped, so this needs typed conversion or a type-directed
  step in the elaborator.
- `Setω₁` and above are not in scope even with `Agda.Primitive` opened.
- A qualified `Agda.Primitive.Setω` without an import is rejected; upstream
  accepts it.
- Diagnostics for clauses separated from their function differ from
  upstream's, though both reject.
- These comparisons were made by hand. An automated differential run over a
  corpus of small sources would find more.
