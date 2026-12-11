-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module unit_eta where

open import Agda.Builtin.Equality

data ⊤ : Set where
  tt : ⊤

same : (x y : ⊤) → x ≡ y
same x y = refl
