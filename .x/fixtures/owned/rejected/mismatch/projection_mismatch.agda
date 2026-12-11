-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module projection_mismatch where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where
record Pair : Set where
  constructor _,_
  field
    first second : ℕ

record Other : Set where
  field
    first : Bool

wrong : Other → ℕ
wrong o = Pair.first o
