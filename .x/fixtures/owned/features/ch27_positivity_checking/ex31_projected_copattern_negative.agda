-- feature: positivity_checking/through_definitions
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- The field of `W` mentions `D` to the left of an arrow, so the projected
-- value carries that negative occurrence into the constructor.
module ch27_positivity_checking.ex31_projected_copattern_negative where

data ⊥ : Set where

record Box (A : Set₁) : Set₁ where
  field unbox : A
open Box

data D : Set
W : Box Set

data D where
  c : unbox W → D

unbox W = D → ⊥
