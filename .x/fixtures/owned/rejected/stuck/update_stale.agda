-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module update_stale where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where
record Pair : Set where
  constructor _,_
  field
    first second : ℕ

p : Pair
p = record (0 , 1) { first = 5 }

wrong : Pair.first p ≡ 0
wrong = refl
