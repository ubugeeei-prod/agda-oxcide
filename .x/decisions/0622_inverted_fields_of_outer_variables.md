# Compare an inverted field with an outer variable's type

`Data.List.Fresh` stopped at 81:29 with an unsolved implicit argument of
`∀[ R ⇒ (S on f) ]`, under the generalized variables `A`, `R`, and `S`.
The smallest program that shows it is

```agda
private variable
  a r : Level
  A : Set a
  R : Rel A r

h : (x : A) → ∀[ R ] → Set
```

It needs generalized variables, a binder before the use, and `∀[_]`
solved by inverting `Arrows`.

## What Agda does

Pinned Agda 2.8.0 with `-v tc.generalize:30 -v tc.meta:30` makes the
metavariables of `R` and of its own `R.A`, `R.a`, and `R.r` before the
signature, in the generalization telescope. The implicit `_n`, `_ls`, and
`_as` of `∀[_]` are made under `x`. Inverting
`Arrows _n _as (Set _r) = R.A → R.A → Set R.r` solves `_n := suc _n₁` and
`_as := _a , _as₁`, then `_a := R.A`. Agda then solves the level field
`_R.a := _ls.fst` from the types of `_a` and `R.A`.

## Decision

[0584](0584_type_inverted_clause_variables.md) adopts the fields of an
inverted record constructor as obligations at the field types. A field
solved to a metavariable that already has an obligation, such as the
generalized `R.A : Set R.a`, compares that obligation's type with the
field's type. It did so only when both obligations were at the same
context level. The obligation of a generalized variable is outside the
signature's binders, so under `x` the comparison was skipped and `_ls.fst`
stayed open.

The comparison now runs when the other obligation's context is no deeper
than the field's. Both values are quoted at the field's level, which is
valid for the shallower one, and its type is the type of the same
metavariable application there.

## Evidence

- A `metas` test accepts the reduced program, as a function signature and
  as a module telescope, and rejects `∀[ P ]` for `P : A → N` with `!=<`,
  as pinned Agda 2.8.0 rejects it with `UnequalTerms`.
- `Data.List.Fresh` checks.

## Corpus

On the testbox, against base `4565142d` with 0623, the standard library goes
from 979 to 986 accepted modules: `Data.List.Fresh`, its `NonEmpty` and
`Properties`, and the modules of 0623. No module of the five fixtures was
lost.
