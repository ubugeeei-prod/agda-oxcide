-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].

{-# OPTIONS --safe --without-K #-}

module projection_cycle where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

record Box : Set where
  constructor box
  field
    unbox : Nat

open Box

predBox : Nat → Box
predBox zero    = box zero
predBox (suc m) = box m

-- n occurs only in the projection of a stuck application. The equation
-- holds for n = 1.
never : (n : Nat) → n ≡ suc (unbox (predBox n)) → ⊥
never n ()

absurd : ⊥
absurd = never 1 refl
