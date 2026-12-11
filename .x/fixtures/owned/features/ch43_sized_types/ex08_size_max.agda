{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-max
-- expect: accept
module ch43_sized_types.ex08_size_max where

-- `_⊔ˢ_` is the least upper bound of two sizes. A binary node's size
-- bounds both subtrees.

open import Agda.Builtin.Size

data Tree : Size → Set where
  leaf : {i : Size} → Tree (↑ i)
  node : {i j : Size} → Tree i → Tree j → Tree (↑ (i ⊔ˢ j))

mirror : {i : Size} → Tree i → Tree i
mirror leaf       = leaf
mirror (node l r) = node (mirror r) (mirror l)
