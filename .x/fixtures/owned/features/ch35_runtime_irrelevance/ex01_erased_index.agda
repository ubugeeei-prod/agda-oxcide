{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/syntax
-- expect: accept
-- `@0` marks an argument as erased: the length index of `_∷_` is not
-- present at run time.
-- note: adapted from the Agda user manual (runtime-irrelevance), MIT license
module ch35_runtime_irrelevance.ex01_erased_index where

open import Agda.Primitive
open import Agda.Builtin.Nat

data Vec {a} (A : Set a) : @0 Nat → Set a where
  []  : Vec A 0
  _∷_ : ∀ {@0 n} → A → Vec A n → Vec A (suc n)
