{-# OPTIONS --two-level --without-K #-}
-- feature: two-level/elimination
-- expect: accept
-- note: adapted from the Agda user manual (two-level), MIT license
module ch47_two_level.ex04_strict_to_fibrant where

-- Strictly equal elements are also equal in the inner sense: matching on
-- the strict equality is allowed for an inner motive.

open import ch47_two_level.ex01_strict_universe
open import ch47_two_level.ex02_strict_equalities

strictToInner : {A : Set} {x y : Outer A} → x ≡ˢ y → ↓ x ≡ ↓ y
strictToInner reflˢ = refl
