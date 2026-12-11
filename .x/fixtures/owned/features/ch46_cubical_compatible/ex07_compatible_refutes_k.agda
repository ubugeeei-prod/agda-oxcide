{-# OPTIONS --cubical-compatible #-}
-- feature: cubical-compatible/without-k
-- expect: reject
-- agda-error: I'm not sure if there should be a case for the constructor refl,
module ch46_cubical_compatible.ex07_compatible_refutes_k where

-- --cubical-compatible implies --without-K, so matching that relies on
-- the K rule is rejected.

open import Agda.Builtin.Equality

uip : {A : Set} {x : A} (p : x ≡ x) → p ≡ refl
uip refl = refl
