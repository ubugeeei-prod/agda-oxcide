{-# OPTIONS --prop #-}
-- feature: sort_system/propomega
-- expect: accept
-- `Propω` hosts large inductive propositions whose constructors take
-- fields at any finite level.
module ch29_sort_system.ex06_large_proposition where

open import Agda.Primitive

data Inhabited : Propω where
  witness : (ℓ : Level) (A : Set ℓ) → A → Inhabited

propω : Setω₁
propω = Propω
