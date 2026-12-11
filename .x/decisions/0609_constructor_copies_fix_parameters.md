# Constructor copies fix their module's parameters

The proof lane found, in 22 of 300 generated cases, that agx accepted
constructors copied by a module application at any parameters:

```agda
module M (n : Nat) where
  data T : Set where mk : T
open M 1 using (mk)
u : M.T 3
u = mk
```

Pinned Agda 2.8.0 rejects this with `UnequalTerms` (1 != 3). Agda also
rejects the pattern `u A.mk = 0 : M.T 3 → Nat` for `module A = M 4`, and
two `open M k using (mk)` with
`CantResolveOverloadedConstructorsTargetingSameDatatype`. agx kept the
original constructor in scope and took its parameters from the expected
type, so it accepted all three. It did so before
`d6fb6b29` as well. The fields were checked at the expected parameters, so
the accepted terms were consistent: `mk : n ≡ 0 → T` from `M 0` used at
`M.T 1` is rejected at `1 ≡ 0`. This was a wrong acceptance, and no proof
of ⊥ came out of it.

## What Agda does

`applySection` copies every definition of the applied module with
`copyDef`. A constructor copy is a constructor whose parameters are the
arguments of the application, and whose free variables are the remaining
telescope of the module that holds the copy (`getDefFreeVars`).

## What agx does

A `Constructors` entity now lists a `scoped_constructor` for each
candidate. Beside the constructor, it holds `fixed`: for a copy, the
`Global` copy of its datatype that the same application makes. That
`Global` applies the datatype to the given arguments, and its `prefix`
and `parameters` follow the module that holds the copy, as for any copied
definition. `Imports.retag` lowers them when that module closes, and a
later application of that module copies them again. One copy of a
datatype serves both its name and its constructors. A copy made only for
the constructors is not counted as a definition of the module.

`Applied_modules.apply` fixes a constructor only when its datatype is a
member of the applied module that takes the applied parameters, under the
same rule as the module's other definitions. Constructors that the module
re-exports from elsewhere stay as they were.

Where a constructor name is used, the uses with fixed parameters are
remembered by the name's token. Two copies of one constructor there are an
error, as in Agda. `Heads.fixed_parameters` evaluates the datatype copy in
the current context and returns its parameters. It inserts metavariables
only for the module parameters the copy still takes, and none for the
datatype's indices. In an expression, `check_constructor` unifies those
parameters with the expected type's and uses them in its place. In a
pattern, the clause compiler unifies them with the parameters of the
scrutinee's type.

## Evidence

- `datatypes` tests: accepted uses through `module A = M 4`,
  `open M 1 using (mk)`, a parameterized re-export (`P.mk` matched at
  `M.T 7`), a nested module (`Q.N.mu : M.N.U 3 5`) and an indexed family.
  Rejected uses at the wrong parameters in an expression, a pattern and a
  nested module, and two overloaded copies. Pinned Agda 2.8.0 accepts and
  rejects the same programs.
- Rejected fixtures `owned/rejected/datatypes/copy_of_mk_{expression,match,overload}.agda`,
  with the upstream error named in each header.
- The proof lane's `MkA`, `MkP`, and `MkOne` are rejected.
- Testbox corpus, compared with the head of
  [0600](0600_omitted_cone_apex.md): agda-categories 437 → 435, the
  standard library 975 → 979, and the Agda fixture 8 → 8. The two
  agda-categories losses are timeouts of `Theory/Lawvere` and
  `Theory/Lawvere/Instance/Identity`, which are at the 30 s limit with
  either build. Alone on arm64, `Lawvere/Instance/Identity` takes 274.06G
  instructions before and 273.69G after. The standard library gains
  `Data.W.Indexed`, `Data.Container.Indexed`,
  `Data.Container.Indexed.Fixpoints.Guarded`, and
  `Codata.Musical.M.Indexed`. An intermediate version that also inserted
  metavariables for a datatype copy's indices lost
  `Data.List.Relation.Binary.Sublist.Propositional` and nine modules that
  import it. That is why only module parameters are inserted.
