{-# OPTIONS --prop #-}
-- feature: prop/hierarchy
-- expect: accept
-- `Prop ℓ : Set (lsuc ℓ)`, and the ω levels follow the same pattern.
module ch31_prop.ex08_hierarchy where

open import Agda.Primitive

p0 : Set₁
p0 = Prop

p1 : Set₂
p1 = Prop₁

pℓ : (ℓ : Level) → Set (lsuc ℓ)
pℓ ℓ = Prop ℓ

pω : Setω₁
pω = Propω
