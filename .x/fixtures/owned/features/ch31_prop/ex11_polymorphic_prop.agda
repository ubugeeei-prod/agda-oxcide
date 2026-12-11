{-# OPTIONS --prop #-}
-- feature: prop/hierarchy
-- expect: accept
-- `Prop` supports universe polymorphism; a type quantifying over all
-- levels lives in `Setω`.
-- note: adapted from the Agda user manual (prop), MIT license
module ch31_prop.ex11_polymorphic_prop where

open import Agda.Primitive

True : ∀ {ℓ} → Prop (lsuc ℓ)
True {ℓ} = ∀ (P : Prop ℓ) → P → P

TrueType : Setω
TrueType = ∀ {ℓ} → Prop (lsuc ℓ)
