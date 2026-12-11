{-# OPTIONS --safe --cubical-compatible --with-K #-}
-- feature: safe_agda/cubical_compatible_with_k
-- expect: reject
-- agda-error: --cubical-compatible and --with-K
-- Cubical constructions prove univalence, which refutes K.
module ch33_safe_agda.ex17_cubical_compatible_k where

data Unit : Set where
  unit : Unit
