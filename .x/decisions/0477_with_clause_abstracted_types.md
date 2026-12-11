# Type with-clause variables at their abstracted types

agx accepted a with-clause that used a pattern variable at its type from
before the abstraction. Pinned Agda 2.8.0 rejects it:

```agda
g P {f} (x ∷ xs) (px ∷ pxs) with f x
... | nothing = 0
... | just v = stale P {f} x px   -- stale expects MAll P (f x)
```

In the parent clause, `px` names an alias that `Clauses.normalize`
defines for the constructor field. Index unification gives the field the
type `MAll P (f x)`. `Abstraction.abstract` replaced `f x` by `w` in the
types of the bound field slots, so the auxiliary telescope had
`px : MAll P w`. The alias did not follow. Two places re-derived it at the
stale type:

- The auxiliary context defined one slot for every parent slot that has a
  definition, at the parent type with the variables renamed. An inline
  `with p ← e` or a `rewrite` bound `px` to that slot.
- An ordinary with-clause re-matches its parent's patterns in the
  auxiliary context. `normalize` gave the new alias the field's type from
  the constructor telescope, `MAll P (f x)`, instead of the type of the
  variable it stands for.

The same stale type blocked 31 standard library modules. For example,
`Data.List.Relation.Unary.All.Properties` line 335 inverts
`with just pv ← px` below `with f x`. The inversion item took `px` at
`MAll P (f x)`, and the split asked `f x ≟ just x`.

## Rule

Agda's with-function telescope holds the parent's pattern variables, each
with the with-expressions abstracted in its type. A with-clause's patterns
are stripped against the parent's patterns: a variable pattern there is
that telescope variable. A dot or forced position is an as-binding at the
type the position has in the parent, and Agda rejects the clause with
IllTypedPatternAfterWithAbstraction when the bound value no longer has
that type.

agx follows this as far as its context records it:

- A constructor field whose value is a bound variable that is not a
  top-level argument is that variable. In `normalize` and in the
  auxiliary definitions, its alias takes the variable's type, which is the
  abstracted one in an auxiliary context. In an ordinary context both
  types are convertible, so ordinary clauses check as before.
- Any other position keeps its parent type: a top-level argument forced to
  another variable, a field forced to a top-level argument, and positions
  whose value is not a variable. If such a position's variable has an
  abstracted type that no longer converts with it, the auxiliary records
  it. A with-clause that names it or writes a dot pattern there is
  rejected with "ill-typed pattern after with abstraction".

Probes against pinned Agda: the stale field use in an ordinary, a renamed
sibling, a nested, a rewrite, and an inline with is rejected; the
abstracted use is accepted in each. A variable forced to another argument
and named in the with-clause, `k P f n a b rfl with f n`, is rejected by
both, as is the dot pattern `.a` in the same place.

## Evidence

Owned fixtures, confirmed by `./x oracle` against pinned Agda 2.8.0:

- `abstracted_fields.agda` (accepted) covers inversion below `with f x`,
  nested with, renamed siblings, rewrite, a dotted index, and inline with.
- `rejected/with/` covers the stale uses and both forced positions.

`abstraction.agda` adds `alias-type` and `alias-restores`: a field alias
reads its variable's abstracted entry, and plugging the with-expression back
restores its parent type. That is a specification of the rule, not a
refinement proof of `abstraction.ml`.

Standard library, checked with the pinned corpus runner at 4 jobs against
the previous checker under the same load (both runs had 25 to 27 load
timeouts, each rechecked by hand with the same result before and after):

- Accepted: `Text.Regex.Properties.Core` and `Text.Regex.SmartConstructors`.
  `∈ε⋆-inv` rewrites with `[]++⁻¹ eq` and then recurses on the field `p`,
  which had kept its type from before the rewrite.
- Moved past the stale field: 18 modules that stopped at
  `Data.List.Relation.Unary.All.Properties` 335:19 now stop at 525:15,
  where `tabulate⁻` asks `tabulate f ≟ []`. That is a split on a stuck
  index, not with-abstraction.
- No module that the previous checker accepted is rejected.

agda-categories: every module that the recorded snapshots accept still
checks.

## Open questions

- agx cannot tell which of two unified pattern variables Agda keeps as
  the variable and which it dots. For two constructor fields forced to
  each other, agx gives the alias the variable's type, where Agda would
  check the position type. Top-level arguments follow Agda.
- The ill-typed check compares variable types only. A forced position
  whose value is not a variable keeps its parent type without a check.
- The record-eta case `proof_lane/repro/etapair.agda`, where Agda solves
  `a , b ≟ _ .snd` by eta, is a unification gap outside with-abstraction
  and is still rejected.
