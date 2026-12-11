-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].
-- f (λ y → g y) and f g are equal by function eta, so they do not account for c.

module level_function_eta_atoms where
open import Agda.Primitive
open import Agda.Builtin.Nat renaming (Nat to ℕ)
module _ (f : (ℕ → ℕ) → Level) (g : ℕ → ℕ) (c : Level) where
  t : Set (f (λ y → g y) ⊔ f g) → Set (f g ⊔ c)
  t X = X
