# 0082: Generalizable variables in parameter telescopes

## Decision

The generalizable variables that the types of the parameters mention become
hidden parameters before all of the written ones, in the order they are first
used, for the telescope of a module, a datatype, and a record, as they become
hidden arguments of a signature. Inside, the name of such a variable is that
parameter. A name that an earlier parameter binds is that parameter and is
not generalized.

For a datatype the number of parameters that were not written is kept beside
it. When its parameters are named again, in `data D A where` after a separate
signature or in a mutual block, the names apply to the parameters that were
written and the others keep the names of their variables.

## Rationale

`module _ (recompute : Recomputable A) where`, with `A` declared by
`variable`, stood in front of 702 modules of the standard library fixture,
and `record Irrelevant (A : Set a)` directly behind it.

Signatures already collected the variables they mention, with the variables
those depend on, and bound them in order. A telescope needs the same for each
parameter in turn; a variable bound for an earlier parameter is then an
ordinary local name and is not bound again.

Without the count, naming the parameters again would have given the first
written name to a parameter that came from a variable. The count is exact
where a guess from the number of names would also accept a definition that
names too few parameters.

## Evidence

Named cases in `declarations_test`: an anonymous and a named module, used
from outside with the variable inferred and given; a name that stays one
parameter throughout a module; and a datatype, a record, and a datatype
defined after its signature. The same sources are accepted by upstream Agda
2.8.0. `Relation.Nullary.Recomputable.Core` and `Function.Definitions` of the
fixture now check; 23 of its 1,187 modules do.

## Correction

The first version put each variable directly before the first parameter that
mentions it, `{a} (A : Set a) {b} (B : Set b)`. Upstream puts them all first,
`{a} {b} (A : Set a) (B : Set b)`, which shows when hidden arguments are given
by position: `M.f {lzero} {lzero} ℕ Bool` is accepted there and
`M.f {lzero} ℕ {lzero} Bool` is not, and it was the other way round here. With
two such parameters the names written after a separate signature were also
given to the wrong parameters, which stopped `Data.Sum.Base`. Named cases
cover both orders for a datatype, a module, and a record.
