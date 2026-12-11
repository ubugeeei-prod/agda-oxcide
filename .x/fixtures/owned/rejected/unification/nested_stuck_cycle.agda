-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].

{-# OPTIONS --safe --without-K #-}

module nested_stuck_cycle where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

down : Nat → Nat
down (suc (suc m)) = m
down _             = zero

-- Two constructors above the stuck call do not make n strongly rigid.
-- The equation holds for n = 2.
never : (n : Nat) → n ≡ suc (suc (down n)) → ⊥
never n ()

absurd : ⊥
absurd = never 2 refl
