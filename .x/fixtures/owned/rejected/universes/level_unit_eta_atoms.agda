-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts]: f x and f tt
-- are equal by record eta, so they do not account for c.

module level_unit_eta_atoms where
open import Agda.Primitive
record ⊤ : Set where
  constructor tt
module _ (f : ⊤ → Level) (x : ⊤) (c : Level) where
  t : Set (f x ⊔ f tt) → Set (f tt ⊔ c)
  t X = X
