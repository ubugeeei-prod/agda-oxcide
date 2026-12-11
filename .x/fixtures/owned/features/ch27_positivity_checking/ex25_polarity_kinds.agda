-- feature: positivity_checking/polarity_pragma
-- expect: accept
-- Each of the five polarities `_ ++ + - *` may be given, one per argument,
-- and fewer polarities than arguments is allowed.
module ch27_positivity_checking.ex25_polarity_kinds where

open import Agda.Builtin.Nat

postulate
  F : Set → Set → Set → Set → Set → Set
  G : Set → Set → Set

{-# POLARITY F _ ++ + - * #-}
{-# POLARITY G ++ #-}

-- Recursive occurrences are allowed in the unused and strictly positive
-- positions; the other positions take an unrelated type here.
data D : Set where
  c : F D D Nat Nat Nat → D
  d : G D Nat → D
