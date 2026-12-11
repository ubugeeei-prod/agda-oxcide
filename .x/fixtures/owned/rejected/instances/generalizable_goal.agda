-- Pinned Agda 2.8.0 rejects this module with [InstanceNoCandidate]:
-- No instance of type Eq x.A was found in scope.

{-# OPTIONS --without-K #-}

module generalizable_goal where

-- Instance search for a goal that mentions a generalizable variable waits
-- until the variable is bound, so [eqNat] cannot solve [x.A := Nat].

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Bool using (Bool; true)
open import Agda.Builtin.Equality using (_≡_)

record Eq (A : Set) : Set where
  field _≈_ : A → A → Bool
open Eq {{...}}

instance
  eqNat : Eq Nat
  eqNat = record { _≈_ = λ _ _ → true }

variable
  A : Set
  x : A

postulate
  q : (x ≈ x) ≡ true
