-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module omega_index where
open import Agda.Primitive
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

data Wrap : Setω where
  wrap : Wrap

bad : Set
bad = Wrap
