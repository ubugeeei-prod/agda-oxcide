-- feature: positivity_checking/polarity_pragma
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- An argument declared negative (`-`) is treated as a negative occurrence.
module ch27_positivity_checking.ex26_polarity_negative where

postulate
  F : Set → Set

{-# POLARITY F - #-}

data D : Set where
  c : F D → D
