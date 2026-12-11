# Constructor copies from enclosing modules, and three solver gaps

Two gaps that [decision 0609](0609_constructor_copies_fix_parameters.md)
left, and two solver gaps behind agda-categories and stdlib failures, each
found by repros against pinned Agda 2.8.0.

## Copies of constructors passed on from around a module

0609 fixed a constructor only when its datatype was a member of the
applied module. A submodule can pass on the constructors of a datatype
declared around it:

```agda
module P (n : Nat) where
  data T : Set where mk : T
  module M (m : Nat) where
    open T public
    k = m
module A = P.M 1 5
u : P.T 3
u = A.mk
```

agx accepted `u`. Agda rejects it with `UnequalTerms` (1 != 3). Its
`copyScope` renames every name in the applied module's scope, and
`applySection` copies each with the arguments that `argsToUse` gives: those
for the parameters of the innermost module that is open both where the
name was declared and where the applied module ends (`commonParentModule`).

agx now records, for each named module when it ends, the sections open
there (`module_sections`). If no member of the applied module is a copy of
the constructor's datatype, the application compares the datatype's
`datatype_sections` with the applied module's and copies the datatype with
the arguments up to the innermost shared section. A datatype in a sibling
module shares only the sections around both, so `open Base public` from a
sibling with its own parameters copies nothing, as in Agda.

Evidence: `datatypes` tests (accepted uses at `P.T 1` in expressions,
patterns, `open P.M 2 7 using (mk)`, a datatype in a parameterless
submodule `P.D`, and anonymous sibling modules; rejected uses at the wrong
parameter), and the rejected fixtures
`owned/rejected/datatypes/copy_of_mk_from_parent{,_match}.agda`.

## Parameter names of a copy

A copy of a constructor takes the parameters that its module still takes,
under that module's names, and then the datatype's own parameters. stdlib's
`Data.List.Relation.Unary.Unique.Setoid.Properties` writes `[] {S = U}`
for the copy that `Unique.Setoid {a ℓ} (S : Setoid a ℓ)` makes of
`AllPairs.[]`. agx matched written arguments against `AllPairs.Core`'s
names, so `{S = U}` became a field argument, and `nil {A = …}` was accepted
where Agda reports `WrongNamedArgument`.

Written hidden arguments now go to the copy's remaining parameters first
(`Heads.written_parameters`), and the datatype's slots the copy fixes take
none.

In a pattern, Agda's `checkParameters` reduces `Def dc []`. A copy that
still takes parameters does not reduce, so nothing is compared. agx made a
metavariable for each such parameter and compared, which could leave them
unsolved: `size U (cons rest) = …` at `Unique U xs` when the copy's
parameter `S` occurs only under `St.Carrier S`. Patterns now compare only
copies that take no parameters (`Heads.pattern_parameters`).

## The sort of a function type solved early

`T = ∀ {A} (f : B → A) → ! ≡ f` with `! : {A : Set} → B → A` left the level
of `_≡_` unsolved. Agda's `assign` compares the sort of a solution when it
solves a metavariable compared as a type (`checkSolutionSort` in
`MetaVars.hs`), which fixes the universe of `A`. agx checks solutions
against their types in `Metas.settle`, but dropped the obligation for
`_≡_`'s `{A}` because its solution `B → A` had no metavariables while its
sort, waiting for `A`'s universe, could not be read yet. An obligation
whose solution is a function type now waits until its sort can be read.
Leftover obligations are discarded when the declaration finishes, as
before.

Evidence: `metas` test with `T` and the record field `!-unique` of an
`IsInitial` record.

## Record constructors of variables as metavariable arguments

`Functor/Monoidal/Construction/Product` (328:26) left the object map of a
product tensor unsolved. Its tensor's `F₀` is
`uncurry′ (zip (curry′ ⊗₁.₀) (curry′ ⊗₂.₀))`; comparing that with the
expected tensor at its function type leaves
`?F₀ (p .fst .fst , p .snd .fst) = ⊗.F₀ (p .fst .fst , p .snd .fst)`.
Agda's `inverseSubst'` treats an argument that is a constructor of a
record with eta and relevant fields as its fields, and maps each field's
variable to the projection of the solution's parameter.

`Rename.invert` now accepts such a constructor when each field is a
distinct variable, a projection of one, or a projection of a projection of
one, that no other argument mentions. The variables are kept at positions
that code the parameter and the field, and the parameter's key holds the
constructor, so that renaming produces `Proj`. `?f (x , x)` stays unsolved,
and a record with an irrelevant field is not inverted, as upstream. This
closes the open question of
[decision 0488](0488_pattern_fragment_metavariables.md): `try_stuck_family`
no longer meets a family over a pair of variables, which is solved when it
is met.

Evidence: `unify` tests (a pair of variables, of a projection, of a nested
projection, a repeated variable, an irrelevant field), `rename` tests, and
a `metas` test with the two nested shapes and `?f (x , x)`.

## Corpus

Testbox, `--jobs 12`, the four changes on `faa7906f` against `faa7906f`:
agda-categories 441 → 445, the standard library 996 → 1004, the Agda
fixture 8 → 8, nothing lost. agda-categories gains
`Functor/Monoidal/Construction/Product` (the record inversion) and
`Category/Cocomplete/Finitely/Properties`,
`Category/Complete/Finitely/Properties` and `Category/Topos`, which import
`Data.List.Relation.Unary.Unique.Setoid.Properties`. The standard library
gains that module, its `Propositional`, `DecSetoid` and `DecPropositional`
siblings (the copy's parameter names and patterns), `Algebra.Solver.Monoid`,
`Data.List.Solver`, `Data.Container.Indexed.WithK` and
`Tactic.RingSolver.Core.Polynomial.Homomorphism.Addition`.

## Open questions

`Category/Construction/Properties/Presheaves/CartesianClosed` (149:24)
binds `λ {F G H}` to the generalized parameters of the canonical
`eval-comp : eval ∘ (curry f ⁂ id) ≈ f`. Pinned Agda orders them `B A C`,
agx `B C A`, so `H` names the wrong presheaf. Solving the newer of two
metavariables first, as Agda's `compareMetas` does, does not change the
order and breaks `Data.Product.Base`; the order comes from how
generalization collects the metavariables of `curry`'s arguments.
