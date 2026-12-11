# Proof search rendering scope

`Prove.synthesize` answers a goal with an assumption or enters a
function goal under a `fresh` binder, and `Prove.render` prints the term
as text that replaces the goal. The text is only correct if every
variable is printed with a name that Agda scopes back to the same de
Bruijn index. `assumption` therefore skips inaccessible names and names
shadowed by an inner entry, using the `seen` accumulator.

The colocated specification in
[`prove.agda`](../../agda-oxcide/prove/prove.agda) models names as lists
of character codes, contexts innermost first, and the goal operations as
abstract `accepts` and `opens` functions. It proves:

- `assumption-scoped`: the index `assumption` returns names an accessible
  entry whose name resolves, innermost first, to that index.
- `render-read` and `synthesize-renders`: every term the modelled search
  returns renders, and reading the rendered text back in the same context
  gives the same term.
- `attempt-fresh`, `attempt-succeeds`, `fresh-defined`, and
  `fresh-unused`: the prime-appending loop of `fresh` returns a name
  outside the context, and one attempt more than the length of the
  longest name in scope always suffices, so the unfuelled native loop
  terminates.

This is a specification proof about the model. It does not prove that
`Elab.goal_names`, `goal_accepts`, `goal_visibility`, and `goal_enter`
behave as the abstract goal, that the candidate type checks, or the
output and search budgets; candidates are still checked by the
elaborator before publication, and `prove_test.ml` remains the
executable evidence for the native search. The search fuel in the model
stands for the native search budget.
