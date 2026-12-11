{-# OPTIONS --two-level --cubical #-}
-- feature: two-level/strict-equality
-- expect: accept
module ch47_two_level.ex14_strict_uip_under_cubical where

-- Even under --cubical the outer level is never homotopical, and the
-- strict equality still satisfies uniqueness of identity proofs.

data _≡ˢ_ {A : SSet} (x : A) : A → SSet where
  reflˢ : x ≡ˢ x

uip : {A : SSet} {x y : A} (p q : x ≡ˢ y) → p ≡ˢ q
uip reflˢ reflˢ = reflˢ
