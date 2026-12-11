# Compare a stuck application's spine only when no clause returns its head

`unify.ml` meets an application `f ā ?m` that waits for a metavariable
against `f ā w`, an application of the same function that is stuck for
good on a neutral argument. Comparing the spines solves `?m := w`.
Agda calls this comparing an application of an injective function. agx
does it when f is constructor-headed or when `returns_distinct_head` shows
that no clause, with the fixed arguments substituted, returns an
application of f. Otherwise it postpones. This record states when the
spine comparison loses no solution.

## What is proved

Module `StuckSpines` of [`unify.agda`](../../agda-oxcide/semantics/core/unify.agda)
models one function on natural numbers with a clause for zero and one for
suc. `Val` holds normal forms: numerals, variables, and stuck calls `call v`
on a neutral argument. The fixed arguments are folded into the clause
bodies `on-zero` and `on-suc`.

- `spine-solves`: the argument w of a stuck call is a solution.
- `spine-forced`: when no clause body is `call w` (`Avoids w`), every
  solution of `apply ?m ≡ call w` is w.
- `forced-avoids`, `forced-iff`: conversely, if every solution is w, then
  no clause body is `call w`. So spine comparison is exact precisely when
  no clause can return the stuck call.
- `Headed`: a constructor-headed function avoids every stuck call.
- `Recursive`: `g zero = zero`, `g (suc n) = g n`. `g (suc x)` and `g x`
  are the same stuck call, though `suc x` and `x` differ, so solving
  `g ?m ≡ g x` with `?m := x` would lose the solution `suc x`.

## Scope

The model omits further arguments that are not fixed, other heads,
clauses that match deeper than one constructor, and how definitional
equality is decided. This is a specification proof. It is not a refinement proof about `unify.ml`.
