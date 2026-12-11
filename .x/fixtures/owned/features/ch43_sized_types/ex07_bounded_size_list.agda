{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-lt
-- expect: accept
-- note: adapted from the Agda user manual (sized-types), MIT license
module ch43_sized_types.ex07_bounded_size_list where

-- `Size< i` is the type of sizes strictly below `i`. A list can store
-- its tail at any smaller size instead of using ↑.

open import Agda.Builtin.Size

data List (i : Size) (A : Set) : Set where
  []  : List i A
  _∷_ : {j : Size< i} → A → List j A → List i A

infixr 5 _∷_

map : {i : Size} {A B : Set} → (A → B) → List i A → List i B
map f []       = []
map f (x ∷ xs) = f x ∷ map f xs
