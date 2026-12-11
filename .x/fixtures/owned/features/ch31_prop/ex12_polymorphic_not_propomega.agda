{-# OPTIONS --prop #-}
-- feature: prop/hierarchy
-- expect: reject
-- agda-error: [UnequalSorts]
-- `∀ {ℓ} → Prop (lsuc ℓ)` lives in `Setω`, not in `Propω`.
module ch31_prop.ex12_polymorphic_not_propomega where

open import Agda.Primitive

TrueType : Propω
TrueType = ∀ {ℓ} → Prop (lsuc ℓ)
