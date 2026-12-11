{-# OPTIONS --safe #-}
-- feature: positivity_checking/polarity_pragma
-- expect: reject
-- agda-error: Cannot use POLARITY pragma with safe flag.
-- POLARITY pragmas are not allowed in safe mode.
module ch27_positivity_checking.ex28_polarity_under_safe where

postulate
  ∥_∥ : Set → Set

{-# POLARITY ∥_∥ ++ #-}
