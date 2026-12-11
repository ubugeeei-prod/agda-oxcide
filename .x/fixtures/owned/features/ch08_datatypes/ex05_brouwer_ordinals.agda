-- feature: datatypes/simple datatypes
-- expect: accept
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex05_brouwer_ordinals where

-- A constructor may take a function returning the datatype: the limit of
-- a sequence of Brouwer ordinals.

open import Agda.Builtin.Nat

data Ord : Set where
  zeroOrd : Ord
  sucOrd  : Ord → Ord
  limOrd  : (Nat → Ord) → Ord

finite : Nat → Ord
finite zero    = zeroOrd
finite (suc n) = sucOrd (finite n)

omega : Ord
omega = limOrd finite
