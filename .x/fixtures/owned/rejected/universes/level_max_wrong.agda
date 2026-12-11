-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module level_max_wrong where
open import Agda.Primitive
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

lift : {a b : Level} → Set a → Set (a ⊔ b)
lift A = A
