-- Pinned Agda 2.8.0 rejects this module with [ConstructorDoesNotFitInData].

module level_index_large where
open import Agda.Primitive
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

data Lifted (ℓ : Level) : Set where
  lifted : Set ℓ → Lifted ℓ
