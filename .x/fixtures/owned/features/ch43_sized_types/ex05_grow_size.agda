{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-indices
-- expect: accept
module ch43_sized_types.ex05_grow_size where

-- Upward size subtyping is implicit. Every bound is below ∞.

open import Agda.Builtin.Size
open import ch43_sized_types.ex01_sized_naturals

grow : {i : Size} → SNat i → SNat (↑ i)
grow n = n

forget : {i : Size} → SNat i → SNat ∞
forget n = n
