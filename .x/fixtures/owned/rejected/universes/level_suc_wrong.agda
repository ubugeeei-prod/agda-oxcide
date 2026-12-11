-- Pinned Agda 2.8.0 rejects this module with [UnequalLevel].

module level_suc_wrong where
open import Agda.Primitive
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

same : (a : Level) → lsuc a ≡ a
same a = refl
