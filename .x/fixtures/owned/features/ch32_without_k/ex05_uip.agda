{-# OPTIONS --without-K #-}
-- feature: without_k/pattern_matching
-- expect: reject
-- agda-error: [SplitError.UnificationStuck]
-- Uniqueness of identity proofs is K in disguise: after the first match,
-- the second needs the deletion rule.
module ch32_without_k.ex05_uip where

open import Agda.Builtin.Equality

uip : {A : Set} {x y : A} (p q : x ≡ y) → p ≡ q
uip refl refl = refl
