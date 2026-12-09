# 0082: Generalizable variables in parameter telescopes

## Decision

The generalizable variables that the type of a parameter mentions become
hidden parameters before it, for the telescope of a module, a datatype, and a
record, as they become hidden arguments of a signature. Inside, the name of
such a variable is that parameter.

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

## Open questions

- `Data.Irrelevant` defines a function by the projection of its result,
  `irrelevant (recompute [ a ]) = a`. Copatterns are not implemented, and 694
  modules import it.
- A variable is generalized for the first parameter that mentions it. Whether
  upstream orders the hidden parameters the same way when several parameters
  share variables was not compared.
