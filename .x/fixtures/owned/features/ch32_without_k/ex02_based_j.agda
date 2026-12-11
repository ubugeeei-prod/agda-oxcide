{-# OPTIONS --without-K #-}
-- feature: without_k/pattern_matching
-- expect: accept
-- Christine Paulin-Mohring's based J is also definable.
-- note: adapted from the Agda user manual (without-k), MIT license
module ch32_without_k.ex02_based_j where

open import Agda.Builtin.Equality

J′ : {A : Set} {x : A} (P : (y : A) → x ≡ y → Set) →
     P x refl → (y : A) (x≡y : x ≡ y) → P y x≡y
J′ P p ._ refl = p
