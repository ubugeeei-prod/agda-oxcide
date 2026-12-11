{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: 0 != 1 of type Nat
module ch45_cubical.ex51_sub_differs_on_one_side where

-- The element must agree with every side of a system.

open import Agda.Builtin.Nat
open import Agda.Builtin.Cubical.Sub renaming (Sub to _[_↦_])
open import ch45_cubical.ex01_path_basics

bad : (i : I) → Nat [ i ∨ ~ i ↦ (λ { (i = i0) → 0 ; (i = i1) → 1 }) ]
bad i = inS 0
