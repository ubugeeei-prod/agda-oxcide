-- feature: positivity_checking/through_definitions
-- expect: accept
-- A projection of a value defined by copatterns keeps the value's
-- position, so `D` occurs strictly positively through the field of `W`.
module ch27_positivity_checking.ex30_projected_copattern_value where

open import Agda.Builtin.Nat

record Box (A : Set₁) : Set₁ where
  field unbox : A
open Box

data D : Set
W : Box Set

data D where
  c : unbox W → D

unbox W = Nat → D
