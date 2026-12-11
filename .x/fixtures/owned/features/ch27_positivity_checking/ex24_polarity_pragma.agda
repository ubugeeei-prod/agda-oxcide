-- feature: positivity_checking/polarity_pragma
-- expect: accept
-- A POLARITY pragma declares a postulated type former strictly positive,
-- which lets it wrap a recursive occurrence.
-- note: adapted from the Agda user manual (positivity-checking), MIT license
module ch27_positivity_checking.ex24_polarity_pragma where

postulate
  ∥_∥ : Set → Set

{-# POLARITY ∥_∥ ++ #-}

data D : Set where
  c : ∥ D ∥ → D
