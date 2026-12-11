-- Pinned Agda 2.8.0 rejects this module with [NotInScope].

module nested_scope where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where
record Pair : Set where
  constructor _,_
  field
    first second : ℕ

module Local where
  hidden : ℕ
  hidden = 0

wrong : ℕ
wrong = hidden
