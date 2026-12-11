{-# OPTIONS --two-level --without-K #-}
-- feature: two-level/strict-equality
-- expect: reject
-- agda-error: I'm not sure if there should be a case for the constructor refl,
module ch47_two_level.ex03_fibrant_uip where

-- The same proof for the inner equality needs K, so --without-K
-- rejects it.

open import Agda.Primitive
open import ch47_two_level.ex02_strict_equalities

uipInner : {a : Level} {A : Set a} {x y : A} (p q : x ≡ y) → p ≡ q
uipInner refl refl = refl
