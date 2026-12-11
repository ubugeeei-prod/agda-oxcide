# 0506 Generalize a record's parameter telescope as a signature

`Categories.Adjoint.Mate` declares

```agda
private
  variable
    o ℓ e : Level
    C D : Category o ℓ e
    L L′ R R′ : Functor C D

record Mate {L : Functor C D}
            (L⊣R : L ⊣ R) (L′⊣R′ : L′ ⊣ R′) … : Set … where
```

`L ⊣ R` needs `R : Functor D C`. Upstream gives every generalized
variable fresh instances of the variables its type mentions, as it does in
a signature, so `R`'s `C` and `D` are solved to the written `D` and `C`.
agx bound the parameters of a datatype or record with a rule decided before
their types were elaborated: a variable's levels were its own, but every
other variable its type mentions was shared by the whole telescope. With
`R : Functor C D` the parameter `L ⊣ R` failed with
`Functor … C D !=< Functor … D C`, the first diagnostic of 24
agda-categories modules.

## Decision

The parameter telescope of a record, with the record's sort after the
colon, is generalized the way module telescopes already were
(`infer_generalized`): the parameters are elaborated with generalizable
variables as metavariables, each with fresh instances of its own
dependencies, and the generalized telescope is then bound. The record's
sort is part of that telescope, so a variable that only the sort mentions
is a parameter too, as in
[0499](0499_generalize_record_sort_variables.md). Datatype telescopes keep
the earlier rule for now; their signature after the colon also holds
indices, and that change needs its own corpus comparison.

Upstream: `Agda.Syntax.Translation.ConcreteToAbstract` generalizes a record
declaration's parameters and signature together (`GeneralizeTelescope`),
and `Agda.TypeChecking.Generalize` creates the instances per variable.

## Evidence

Agda 2.8.0 and agx accept the unit case in `records_test.ml`, where `g`
gets the type `Y → X` although the variable is declared `X → Y`.

A testbox comparison of the whole corpus against `30b0816e`, with the
nested-module application fix of the following commit, accepted 300 of
502 agda-categories modules against 284 and kept every standard library
module, with the same output for every module accepted before.
