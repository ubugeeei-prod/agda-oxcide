# Settle the parameter positivity of a mutual group together

`Data.List.Kleene.Base` declares a non-empty list and a possibly empty list
as one mutual group:

```agda
record _+ {a} (A : Set a) : Set a
data _* {a} (A : Set a) : Set a
record _+ A where
  inductive
  field
    head : A
    tail : A *
data _* A where
  [] : A *
  ∹_ : A + → A *
```

`Tactic.RingSolver.Core.Polynomial.Base` nests its polynomials through
`Coeff n +`. agx rejected `Poly` because it found `Poly` "in an argument of
`_+` not known to be strictly positive". Pinned Agda 2.8.0 accepts the module.

agx computed the parameter positivity of each datatype when that datatype was
completed. The record `_+` is completed before `_*` is defined, so `A` in
`A *` counted as not strictly positive. Upstream computes the occurrences of
the parameters from the occurrence graph of the whole mutual block
(`Agda.TypeChecking.Positivity`), so a parameter can pass through a datatype
of the block that is defined later.

`Positivity.close` now settles the parameters of the group before it checks
the group. It starts with every parameter of the group strictly positive and
recomputes each datatype's parameters from the current values until nothing
changes. This yields the greatest fixed point: a cycle of strictly positive
positions keeps its parameters, and a negative occurrence anywhere in the
group spreads to every datatype that passes the parameter on. Each round
drops at least one parameter, so the number of rounds is bounded by the
number of parameters in the group. The value computed at completion remains
in place until the group closes.

The implicit level argument of `A *` in the field of `_+` was a solved
metavariable applied to the context, and the parameter check did not look
through it. Upstream instantiates a definition fully before computing its
occurrences. `Positivity.fields` now replaces solved metavariables in the
constructor type.

Evidence (pinned Agda 2.8.0 and agx agree on each case):

- accepted: the Kleene group used under `data T where node : T + → T`, both
  in one file and imported;
- accepted: `data D (A B : Set) where c : A → D B A → D A B` used as
  `D T ℕ`, where the parameter moves to another position of the recursive
  occurrence (the previous rule only allowed a parameter in its own
  position);
- rejected: a group `P`/`S` where `S` has `(A → ⊥) → S A`, used as `P T`;
- rejected: `c : (B → ⊥) → D B A → D A B` used as `D T T`.

The `positivity` tests cover these cases. `Data.Record` and
`Tactic.RingSolver.Core.Polynomial.Base` also needed the changes in
[0558](0558_skip_operator_forms_that_strand_an_atom.md) and
[0559](0559_eta_contract_call_arguments_for_termination.md). Together the
three changes took the stdlib sweep from 937 to 939 modules accepted, with
no regressions. The modules that depend on `Polynomial.Base` now stop at
termination in `Polynomial.Semantics`.
