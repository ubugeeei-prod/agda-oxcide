{-# OPTIONS --prop #-}
-- feature: prop/usage
-- expect: accept
-- Prop-valued relations are best defined by recursion; their induction
-- principle matches on the Nat arguments, not on the proof.
-- note: adapted from the Agda user manual (prop), MIT license
module ch31_prop.ex05_recursive_relation where

open import Agda.Builtin.Nat

data ⊥ : Prop where
record ⊤ : Prop where
  constructor tt

_≤_ : Nat → Nat → Prop
zero  ≤ y     = ⊤
suc x ≤ zero  = ⊥
suc x ≤ suc y = x ≤ y

module _ (P : (m n : Nat) → Set)
  (pzy : (y : Nat) → P zero y)
  (pss : (x y : Nat) → P x y → P (suc x) (suc y)) where

  ≤-ind : (m n : Nat) → m ≤ n → P m n
  ≤-ind zero    y       pf = pzy y
  ≤-ind (suc x) (suc y) pf = pss x y (≤-ind x y pf)
  ≤-ind (suc _) zero    ()
