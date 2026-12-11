{-# OPTIONS --without-K #-}
-- feature: without_k/pattern_matching
-- expect: accept
-- Matching `refl` on `x ≡ y` unifies two distinct variables, which
-- --without-K allows: the J rule is definable.
-- note: adapted from the Agda user manual (without-k), MIT license
module ch32_without_k.ex01_axiom_j where

open import Agda.Builtin.Equality

J : {A : Set} (P : (x y : A) → x ≡ y → Set) →
    ((x : A) → P x x refl) → (x y : A) (x≡y : x ≡ y) → P x y x≡y
J P p x .x refl = p x
