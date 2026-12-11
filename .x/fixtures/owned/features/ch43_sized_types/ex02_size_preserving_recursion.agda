{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-indices
-- expect: accept
module ch43_sized_types.ex02_size_preserving_recursion where

-- Division recurses on `monus m n`. The size in the type of `monus`
-- tells the termination checker that the result is no larger than `m`,
-- so the call on `suc m` is a decrease.

open import Agda.Builtin.Size
open import ch43_sized_types.ex01_sized_naturals

div : {i : Size} → SNat i → SNat ∞ → SNat i
div zero    _ = zero
div (suc m) n = suc (div (monus m n) n)
