# A projection keeps the position of its record value

The coverage lane found a module that pinned Agda 2.8.0 accepts and agx
rejected:

```agda
record Box (A : Set₁) : Set₁ where
  field unbox : A
open Box

data D : Set
W : Box Set

data D where
  c : unbox W → D

unbox W = ℕ → D
```

agx reported that `D` occurs in the definition of `W-unbox`, which occurs
in `W`, which occurs "under a projection" in the type of `c`. The positivity
checker treated every occurrence under a projection as not strictly
positive. Upstream (`Agda.TypeChecking.Positivity`) reads a projection as
an elimination of its record value and keeps that value's position.
`unbox W` is strictly positive in `W`, and `ℕ → D` is strictly positive in
`D`, so the cycle from `D` back to itself is strictly positive.

`Positivity` now scans the record value of a projection at the place of
the projection. This holds both for the `Proj` form and for a projection
function applied to its record value. The record's parameters in the
latter form stay arguments of an unknown function, as before. The now
unused `Projected` place is gone.

Soundness is unchanged where it matters. With `unbox W = D → ⊥`, `D` still
occurs to the left of an arrow inside `W`'s field, and agx rejects the
module as Agda does. A projected value that itself stands to the left of
an arrow is still negative.

Evidence: a `positivity` test covers both notations and both rejections.
The new feature cases `ch27_positivity_checking/ex30` and `ex31` match
pinned Agda 2.8.0, and `./x oracle --features ch27` matched all 31 cases.
No existing feature case or rejected fixture changed, and the stdlib
sweep is unchanged.
