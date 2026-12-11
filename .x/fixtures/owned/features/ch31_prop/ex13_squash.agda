{-# OPTIONS --prop #-}
-- feature: prop/squash
-- expect: accept
-- A Prop data type may take arguments from `Set ℓ′` with `ℓ′ ≤ ℓ`; this
-- gives the propositional squash and its eliminator into Prop.
-- note: adapted from the Agda user manual (prop), MIT license
module ch31_prop.ex13_squash where

data Squash {ℓ} (A : Set ℓ) : Prop ℓ where
  squash : A → Squash A

squash-elim : ∀ {ℓ₁ ℓ₂} (A : Set ℓ₁) (P : Prop ℓ₂) →
              (A → P) → Squash A → P
squash-elim A P f (squash x) = f x
