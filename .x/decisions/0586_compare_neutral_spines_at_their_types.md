# Compare the arguments of one head at the head's type

Agda accepts

```agda
same : (g : ⊤ → Bool) (y z : ⊤) → g y ≡ g z
same g y z = refl
```

and agx rejected it with `g y ≡ g y !=< g y ≡ g z`. In the pinned Agda
2.8.0 trace (`-v tc.conv:50`), `compareAtom` reaches two neutral terms
with the same head. `compareElims` then walks their arguments with the
head's type `⊤ → Bool`. It compares `y = z : ⊤`, and because `⊤` is an
eta record type, `compareTerm` accepts the comparison (`⊤ is eta record
type`, `solved = True`).

agx's unifier compares values without their types, so it cannot apply
eta for singleton types to variables. A typed comparison already ran after
an untyped failure: `Unify.equate_types` walked the arguments of a
datatype at its telescope (`equate_argument`). That comparison treated two
variables of a singleton type as equal, but it stopped at any other
neutral argument.

## Decision

`equate_argument` now follows `compareElims` for two applications of one
head:

- When the head is a variable in scope, it uses the variable's type, which
  the caller supplies as `~variable_type`. The elaborator passes a
  stack-allocated lookup into the context (`Context.slot_type`).
- When the head is a definition, or a call that is stuck on a variable
  (`VBlocked` with the rigid blocker), it uses the global type. A call that
  is blocked on a metavariable may still reduce, so it is not compared.
- It compares each relevant argument at the domain and instantiates the
  codomain with the left argument. Irrelevant arguments need no
  comparison.

Two applications of variables in scope are equal at a singleton type,
whatever their spines.

This makes the comparison more complete, and it stays sound: equal
arguments give equal applications. It runs only after the untyped
comparison has failed, so successful comparisons do not pay for it.

## Evidence

- `expression_test` "should compare applications of one head at its
  argument types" contains the reported program, the same comparison
  under a family `T d` that reduces to `⊤` in each clause, a postulated
  family, a stuck postulate under `suc`, and an irrelevant argument. Pinned
  Agda 2.8.0 accepts all of them. The rejected variants (`Bool`
  arguments, a differing relevant argument after a `⊤` argument, and
  `Q true ≡ Q false`) are rejected by Agda with `UnequalTerms` and by agx
  with `!=<`.
- `unify_test` "should compare applications of one head at its domains"
  covers a variable head, a definition head, a rigidly stuck call,
  partial applications of different lengths, a head type that is not a
  function, and a call blocked on a metavariable.
- On five standard library roots (`Data.Nat`, `Data.List`,
  `Data.Rational`, `Data.Integer` and `Data.Fin` properties, `--jobs 1`),
  wall time is 1.04–1.07 s before the change and 1.04–1.09 s after. Peak
  resident memory is 136–137 MB in both.

## Open questions

- Comparisons that the unifier makes itself, such as retried postponed
  equations or arguments nested under a constructor that it compares
  directly, are still untyped. A complete `compareAs` needs the context
  types inside `Unify`.
- Projections in a spine (`x .fst`) end the typed comparison.
