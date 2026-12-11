{-# OPTIONS --safe --large-indices --without-K #-}
-- feature: safe_agda/large_indices
-- expect: reject
-- agda-error: --without-K and --large-indices
-- --large-indices with --without-K is known to be inconsistent. (Agda also
-- reports the default --forced-argument-recursion combination.)
module ch33_safe_agda.ex23_large_indices_without_k where

data Unit : Set where
  unit : Unit
