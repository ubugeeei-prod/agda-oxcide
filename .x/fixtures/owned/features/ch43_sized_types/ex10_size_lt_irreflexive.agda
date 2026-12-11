{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-lt
-- expect: reject
-- agda-error: when checking that the expression i has type Size< i
module ch43_sized_types.ex10_size_lt_irreflexive where

-- `Size< i` holds only sizes strictly below `i`, so a size variable is
-- not below itself. A finite size cannot witness its own decrease.

open import Agda.Builtin.Size

below : (i : Size) → Size< i
below i = i
