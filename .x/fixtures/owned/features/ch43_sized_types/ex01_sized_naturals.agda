{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-indices
-- expect: accept
module ch43_sized_types.ex01_sized_naturals where

-- A sized type carries an upper bound on the depth of its values. Each
-- constructor takes the bound of its argument and returns its successor.

open import Agda.Builtin.Size

data SNat : Size → Set where
  zero : {i : Size} → SNat (↑ i)
  suc  : {i : Size} → SNat i → SNat (↑ i)

-- Subtraction never makes its first argument larger. The type says so.
monus : {i : Size} → SNat i → SNat ∞ → SNat i
monus zero    _       = zero
monus (suc m) zero    = suc m
monus (suc m) (suc n) = monus m n
