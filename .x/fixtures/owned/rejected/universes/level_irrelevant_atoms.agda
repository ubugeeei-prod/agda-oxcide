-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts]: f 0 and f 1 are
-- equal by irrelevance, so they do not account for c.

module level_irrelevant_atoms where
open import Agda.Primitive
open import Agda.Builtin.Nat renaming (Nat to ℕ)
record ⊤ : Set where
  constructor tt
module _ (f : .ℕ → Level) (c : Level) where
  t : Set (f 0 ⊔ f 1) → Set (f 0 ⊔ c)
  t X = X
