# Erase generalizable variables and declarations as Agda 2.8.0 does

[Decision 0533](0533_erasure.md) implemented quantity 0 for binders,
definitions, constructors, and fields. It refused the rest of Agda's erasure
annotations. The agda2hs base library needs them all: `Haskell/Prim.agda`
declares `variable @0 ℓ : Level`, and its `case_of_` takes an erased
instance, `@0 {{ a' ≡ a'' }} → b`.

## Generalizable variables

`createGenValue` (`Agda.TypeChecking.Generalize`) gives the metavariable for a
generalizable variable the declared modality of the variable. It also records
the declaration's `ArgInfo`, and that info becomes the hidden binder in the
generalized telescope. agx records `@0` on the variable declaration. The
binder that a signature generalizes over is erased, and so is a binder that a
module, datatype, or record telescope binds. A use of the variable at run
time is then `[VariableIsErased]`, as in Agda.

## Erased non-dependent domains

`@0 {{A}} → B` takes an erased instance. agx checks an erased arrow the way it checks an ordinary
arrow, with three changes: the binder has quantity 0, the domain is checked
in compile-time mode, and an instance stays available to instance search.

## Evidence

Probes against Agda 2.8.0 agreed with agx: an erased index variable in a
`Vec`-style datatype and its use under `{@0 m : ℕ}` are accepted. A run-time
use of an erased variable in a clause or in a module telescope is rejected,
and so is an erased instance returned at run time. `definitions_test`,
`expression_test`, and `check_test` pin these. Feature cases ch22 ex21
(accept) and ex22 (reject, `[VariableIsErased]`) now agree with Agda. They
were refused before.
