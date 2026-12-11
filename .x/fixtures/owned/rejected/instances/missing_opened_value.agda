-- Pinned Agda 2.8.0 rejects this module with [InstanceNoCandidate].

{-# OPTIONS --safe --without-K #-}

module missing_opened_value where

-- A field opened with {{...}} needs an instance of its record type.

open import Agda.Builtin.Bool using (Bool; true)
open import Agda.Builtin.Nat using (Nat; zero)

record Eq (A : Set) : Set where
  field
    _==_ : A → A → Bool

open Eq {{...}}

instance
  eqBool : Eq Bool
  eqBool = record { _==_ = λ _ _ → true }

compared : Bool
compared = zero == zero
