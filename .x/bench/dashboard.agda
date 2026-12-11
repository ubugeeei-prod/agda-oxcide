{-# OPTIONS --safe --without-K #-}

module dashboard where

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

data _≤_ : Nat → Nat → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

-- A progress bar cannot present more completed work than its stated scope.
filled : Nat → Nat → Nat
filled zero done = zero
filled (suc total) zero = zero
filled (suc total) (suc done) = suc (filled total done)

bounded : ∀ total done → filled total done ≤ total
bounded zero done = z≤n
bounded (suc total) zero = z≤n
bounded (suc total) (suc done) = s≤s (bounded total done)

eligible : Bool → Nat → Bool
eligible true incomplete = false
eligible false zero = true
eligible false (suc incomplete) = false

incomplete-is-ineligible : ∀ dirty incomplete →
  eligible dirty (suc incomplete) ≡ false
incomplete-is-ineligible true incomplete = refl
incomplete-is-ineligible false incomplete = refl

dirty-is-ineligible : ∀ incomplete → eligible true incomplete ≡ false
dirty-is-ineligible incomplete = refl

-- Native tests cover paired CSV samples and SVG escaping. This model scopes
-- the count and the snapshot guard. Native refinement remains open.
