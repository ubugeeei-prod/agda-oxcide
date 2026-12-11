{-# OPTIONS --prop #-}
-- feature: prop/limitations
-- expect: accept
-- An equality type in Prop can be declared; it is useful for refuting
-- impossible equations.
-- note: adapted from the Agda user manual (prop), MIT license
module ch31_prop.ex16_prop_equality where

open import Agda.Builtin.Nat

data ⊥ : Prop where

data _≐_ {ℓ} {A : Set ℓ} (x : A) : A → Prop ℓ where
  refl : x ≐ x

0≢1 : 0 ≐ 1 → ⊥
0≢1 ()
