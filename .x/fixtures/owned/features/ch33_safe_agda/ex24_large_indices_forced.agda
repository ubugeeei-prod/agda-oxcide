{-# OPTIONS --safe --large-indices --forced-argument-recursion #-}
-- feature: safe_agda/large_indices
-- expect: reject
-- agda-error: --large-indices and --forced-argument-recursion
-- --large-indices with --forced-argument-recursion is known to be
-- inconsistent.
module ch33_safe_agda.ex24_large_indices_forced where

data Unit : Set where
  unit : Unit
