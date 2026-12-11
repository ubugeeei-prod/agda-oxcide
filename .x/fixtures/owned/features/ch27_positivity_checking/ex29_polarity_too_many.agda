{-# OPTIONS --warning=error #-}
-- feature: positivity_checking/polarity_pragma
-- expect: reject
-- agda-error: TooManyPolarities
-- At most one polarity per argument of the postulate may be given. Extra
-- polarities are reported as a warning, made fatal here by --warning=error.
module ch27_positivity_checking.ex29_polarity_too_many where

postulate
  F : Set → Set

{-# POLARITY F ++ ++ #-}
