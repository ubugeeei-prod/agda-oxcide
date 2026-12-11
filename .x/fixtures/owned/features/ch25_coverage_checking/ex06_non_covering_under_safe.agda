{-# OPTIONS --safe #-}
-- feature: coverage_checking/non_covering_pragma
-- expect: reject
-- agda-error: Cannot use NON_COVERING pragma with safe flag.
-- NON_COVERING is unsafe, so --safe forbids it.
module ch25_coverage_checking.ex06_non_covering_under_safe where

data ⊥ : Set where

data Unit : Set where
  unit : Unit

{-# NON_COVERING #-}
bad : Unit → ⊥
bad ()
