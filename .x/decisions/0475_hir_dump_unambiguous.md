# The HIR dump's precedence printer is unambiguous

`term` in [`hir_dump.ml`](../../agda-oxcide/semantics/dump/hir_dump.ml)
prints a core term with parentheses only where `group` asks for them.
[Decision 0440](0440_hir_dump_byte_budget.md) proved the byte budget and
the precedence table, but nothing showed that the minimal parentheses
still determine the term.

The section "The precedence printer is unambiguous" of
[`hir_dump.agda`](../../agda-oxcide/semantics/dump/hir_dump.agda), module
`RoundTrip`, models terms (variables, λ, Π, application, projection) and
the printer's lexemes as tokens. `print` follows `term`: a λ prints as
`λ (x) → body`, a Π as `(x : A) → B`, an application as the function at
application precedence and the argument at projection precedence, and a
projection as the record at projection precedence and its field. A
grammar of mutually inductive relations reads the tokens with maximal
munch for application spines and field chains. It proves:

- `arrow-reads`, `roundtrip`: the printed tokens of every term, followed
  by anything that cannot continue an application, read back as that
  term.
- `det-arrow`: the grammar reads each token list in at most one way. A
  parenthesis followed by a binder name opens a Π, never a group
  (`arrow-name`).
- `unambiguous`, `print-injective`: two terms that print alike are equal.

The model assumes that the text splits into these tokens, so names and
atoms are single tokens without parentheses. It omits implicit and
instance binders, irrelevance marks, sorts, literals, and the value
printer. This is a specification proof about the model, not a proof
about `hir_dump.ml`. The snapshot tests in `hir_dump_test.ml` check the
printed bytes.
