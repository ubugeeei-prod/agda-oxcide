# 0499 Generalize the variables of a record's sort as parameters

agda-categories declares records whose sort mentions generalizable variables
that no parameter binds:

```agda
private
  variable
    o ℓ e : Level

record -2-Category : Set (suc (o ⊔ ℓ ⊔ e)) where
  field
    cat : Category o ℓ e

record SubCat (I : Set i) : Set (o ⊔ ℓ ⊔ i ⊔ suc ℓ′) where
```

agx generalized only the variables that the parameters' types mention and
checked the sort as a plain expression, so `o` in the sort reported
`a generalizable variable can only be used in a type signature`. That was
the first diagnostic of 12 modules at dd5fbe1 (`Categories.Minus2-Category`,
`Categories.Category.SubCategory`, and their importers).

## Decision

For a record, the generalizable variables that the sort after the colon
mentions join those of the parameter telescope. They are bound as hidden
parameters before the written ones, in order of first mention, exactly as
the parameters' variables already are; a variable that a parameter's type
already uses is shared. A record with no written parameters now gets the
same treatment. Users then supply such a parameter by name, as
`SubCat {ℓ′ = ℓ′} I` does.

Upstream generalizes a record declaration's signature as a whole and turns
every generalized variable into a parameter, since a record has no indices
(`Agda.Syntax.Translation.ConcreteToAbstract`, `RecordSig` with
`GeneralizeTelescope`). Datatypes are unchanged here: agx generalizes the
part of their signature after the colon as the signature of the type, and
a datatype can have indices.

## Evidence

Agda 2.8.0 and agx accept the unit case in `records_test.ml`, which
instantiates such a parameter by position and by name.
