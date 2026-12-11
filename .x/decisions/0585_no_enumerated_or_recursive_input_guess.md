# Stop guessing inputs by enumeration or from a recursive call

`Metas.recover_constructor` had two recoveries left after
[0552](0552_no_zero_input_guess.md). Both ran on equations that were
still postponed when a declaration finished, and both solved a
metavariable by guessing:

- `enum_input` took a blocked type family `F ?x = T` whose input ranged
  over a small enumeration. It evaluated `F` on every constructor and kept
  the only one whose result had `T`'s head or was convertible with `T`.
- `recursive_input` took `f ?x = c (f y)`. It built a candidate input
  from the constructors whose fields could be filled by the arguments of
  the recursive call `f y`. It kept the only candidate whose result was
  convertible with `c (f y)`.

Upstream has neither step. It inverts a blocked call through its clauses
([0550](0550_injectivity_inversion_in_unify.md)), compares two neutral
calls of the same function by their arguments, and otherwise leaves the
equation unsolved. When every clause of `F` or `f` has a different head,
inversion already solves both equations. When two clauses share a head,
upstream does not invert, and the guesses accepted programs that pinned
Agda 2.8.0 rejects with `UnsolvedMetaVariables`:

```agda
F : B → Set
F t = V z
F f = V (s z)

x : F _      -- only t fits, but both clauses return V
x = v z
```

```agda
f : L → N
f nil = z
f (a l) = s (f l)
f (b n) = s z

g : (y : L) → f _ ≡ s (f y)   -- only a y fits, but two clauses return s
g y = refl
```

`owned/rejected/metas/enumerated_input_guess.agda` and
`recursive_input_guess.agda` are these programs. The metas test
`Result first A = Tag A One; Result second A = Tag One A` with
`checked : Tag One Two; checked = make` was accepted by the enumeration.
Pinned Agda 2.8.0 leaves `Result _c _A =< Tag One Two` blocked on `_c`,
so the test now expects rejection.

`Unify.try_stuck_family` keeps only the eta record inversion
(`?F (x , y) = T`) and the list append cancellation.
It no longer takes a recovery callback.

## Corpus

[0552](0552_no_zero_input_guess.md) recorded that removing these
recoveries cost 165 standard library modules, at `Data.Fin.Properties`
699:49 and `Data.Product.Nary.NonDependent` 154:33. That measurement
predates inversion. At the current base, both modules check without the
recoveries. On the testbox, at base `004a22c0`, this change together with
[0586](0586_compare_neutral_spines_at_their_types.md) and
[0587](0587_inversion_depth_limit.md) accepts the same 956 standard library
modules. agda-categories goes from 408 to 411:
`Categories.Category.Cocartesian`, its `Bundle`, and
`Categories.Category.Cocomplete.Finitely` checked before the time limit,
where they had timed out. No module of the five fixtures was lost.

## Open questions

- The list append cancellation in `recover_blocked_suffix` solves
  `xs ++ a = xs ++ b` by cancelling the common prefix. It has not yet been
  compared with upstream's handling of two calls blocked on the same
  metavariable.
