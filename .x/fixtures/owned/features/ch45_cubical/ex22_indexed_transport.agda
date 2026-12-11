{-# OPTIONS --cubical #-}
-- feature: cubical/indexed-inductive-types
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex22_indexed_transport where

-- Matching on an inductive family whose indices are all variables
-- extends to transports along the indices, so these lemmas compute on
-- `reflEq` and on transported values alike.

open import Agda.Builtin.Bool
open import ch45_cubical.ex01_path_basics
open import ch45_cubical.ex17_glue_univalence

data Eq {ℓ : Level} {A : Set ℓ} (x : A) : A → Set ℓ where
  reflEq : Eq x x

symEq : {ℓ : Level} {A : Set ℓ} {x y : A} → Eq x y → Eq y x
symEq reflEq = reflEq

transpEq : {ℓ : Level} {A B : Set ℓ} → Eq A B → A → B
transpEq reflEq x = x

pathToEq : {ℓ : Level} {A : Set ℓ} {x y : A} → x ≡ y → Eq x y
pathToEq {x = x} p = transp (λ i → Eq x (p i)) i0 reflEq

symOnRefl : {A : Set} {x : A} → symEq (reflEq {x = x}) ≡ reflEq
symOnRefl = refl

transpOnUa : transpEq (pathToEq (ua (idEquiv Bool))) ≡ λ x → x
transpOnUa = refl
