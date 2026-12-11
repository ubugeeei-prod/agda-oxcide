{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-indices
-- expect: reject
-- agda-error: ↑ i !=< i of type Size
module ch43_sized_types.ex06_shrink_size where

-- Size subtyping only goes up: a value bounded by `↑ i` is not bounded
-- by `i`. Accepting this would let recursion use a fake decrease.

open import Agda.Builtin.Size
open import ch43_sized_types.ex01_sized_naturals

shrink : {i : Size} → SNat (↑ i) → SNat i
shrink n = n
