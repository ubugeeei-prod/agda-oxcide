{-# OPTIONS --two-level --without-K #-}
-- feature: two-level/strict-equality
-- expect: accept
-- note: adapted from the Agda user manual (two-level), MIT license
module ch47_two_level.ex02_strict_equalities where

-- Homotopical options such as --without-K govern only `Set`. The strict
-- equality in `SSet` still satisfies uniqueness of identity proofs.

open import Agda.Primitive

infix 4 _≡ˢ_ _≡_

data _≡ˢ_ {a : Level} {A : SSet a} (x : A) : A → SSet a where
  reflˢ : x ≡ˢ x

data _≡_ {a : Level} {A : Set a} (x : A) : A → Set a where
  refl : x ≡ x

uip : {a : Level} {A : SSet a} {x y : A} (p q : x ≡ˢ y) → p ≡ˢ q
uip reflˢ reflˢ = reflˢ
