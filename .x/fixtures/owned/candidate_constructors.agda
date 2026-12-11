{-# OPTIONS --safe --without-K #-}

module candidate_constructors where

-- A constructor declared in an instance block is an instance candidate,
-- and the goal determines its datatype's parameters. Pinned Agda 2.8.0
-- accepts this module.

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Nat using (Nat; zero)

data IsTrue : Bool → Set where
  instance
    itsTrue : IsTrue true

guarded : (b : Bool) → {{IsTrue b}} → Bool
guarded b = b

checked : Bool
checked = guarded true

same : {A : Set} (x : A) → {{x ≡ x}} → A
same x = x

reflexive : Nat
reflexive = same zero

local : {A : Set} (x : A) → ({{x ≡ x}} → A) → A
local x f = f
