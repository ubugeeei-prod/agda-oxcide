# Inserted hidden lambdas have no reflected index

Unquoting a visible `lam` against a function type whose domain is hidden
inserts a hidden lambda first, as for a written lambda. agx then numbered
the inserted variable when it read a reflected `var`. Agda resolves each
reflected variable to a name before it checks the abstract syntax
(`Agda.Syntax.Translation.ReflectedToAbstract`), so the variables it
inserts while checking have no number.

The difference was a wrong acceptance. In

```agda
f : Set → {B : Set} → B → Set
f = unquote (λ h → unify h (lam visible (abs "S" (lam visible (abs "b" (var 1 []))))))
```

`var 1` is `S` for Agda, but agx read it as the inserted `B`, accepted
`f Nat {Bool} true ≡ Bool` by `refl`, and rejected `f Nat {Bool} true ≡ Nat`.

## Decision

The interpreter keeps the slots of the hidden lambdas it inserts, and a
reflected variable is numbered over the other variables of the context.

## Evidence

Pinned Agda 2.8.0 rejects `ch49/ex30_inserted_lambdas_have_no_index` with
`Nat != Bool of type Set`, and accepts the two equations of
`metaprograms_test.ml` that agx now accepts; agx rejects the equation that
Agda rejects.

## A lambda without a function type

agx refused to unquote a `lam` whose expected type is not a function type
of the lambda's visibility, such as the argument of `id` in
`def (quote id) (vArg (lam visible (abs "x" (var 0 []))) ∷ [])`, where the
type is a metavariable. Agda's `checkLambda` then gives the lambda a
function type of new metavariables and makes it equal to the expected
type (`dontUseTargetType`). agx now does the same: the domain and the
codomain are new types, and a mismatch, such as a lambda where a natural
number is expected, is the type error Agda reports. Pinned Agda 2.8.0
accepts and rejects the cases of `metaprograms_test.ml` as agx does,
including a lambda checked against `Nat`, which both reject.
