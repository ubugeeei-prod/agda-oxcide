# Stop guessing an input that makes a call return zero

`Metas.recover_zero_input` solved `f ?x = 0`, after the equation had been
postponed, by enumerating the constructors of `?x`'s type and taking the
only one for which `f` returned zero while every other returned a
positive natural. Upstream has no such step: it inverts `f` through its
clauses ([0550](0550_injectivity_inversion_in_unify.md)) and otherwise
leaves the equation unsolved.

The guess also accepted programs that Agda rejects. With

```agda
data V : Bool → Set where
  a : V true
  b : V false

rank : ∀ {x} → V x → Nat
rank a = zero
rank b = zero
```

`prove {i = _} refl : rank i ≡ 0` at `i : V true` was solved with `a`,
because `b` was excluded by its index. Both clauses of `rank` return
`zero`, so upstream does not invert `rank`, and pinned Agda 2.8.0 reports
`UnsolvedMetaVariables`. The owned fixture
`rejected/metas/zero_input_guess.agda` is this program, and agx now
rejects it at the same position.

## Corpus

The guess was removed only after inversion landed. On the testbox, at
the same base, the standard library and agda-categories accept the same
modules with and without it, so no corpus module depended on it once
inversion is available.

The other recoveries in `Metas.recover_constructor`, `enum_input` and
`recursive_input`, are guesses of the same kind. Without them the
standard library falls from 944 to 779 accepted modules: 154 fail at
`Data.Fin.Properties` 699:49 (`uncurry combine (remQuot {n} k i)`) and 11
at `Data.Product.Nary.NonDependent` 154:33. They stay until an upstream
mechanism covers those equations.
