-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts]: f x and f tt
-- are convertible atoms, so Set (f tt ⊔ c) is not Set (f x ⊔ f tt), and
-- accepting it would give Set : Set.

module level_convertible_atoms where
open import Agda.Primitive
record ⊤ : Set where
  constructor tt

module M (f : ⊤ → Level) (x : ⊤) (c : Level) where
  idA : Set (f x ⊔ f tt) → Set (f x ⊔ f tt)
  idA X = X
  down : Set (f tt ⊔ c) → Set (f x ⊔ f tt)
  down = idA

open M (λ _ → lzero) tt (lsuc lzero)

U : Set
U = down Set

TypeInType : Set
TypeInType = down Set
