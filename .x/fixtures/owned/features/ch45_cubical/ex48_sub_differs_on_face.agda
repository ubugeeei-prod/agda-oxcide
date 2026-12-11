{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: 1 != 0 of type Nat
module ch45_cubical.ex48_sub_differs_on_face where

-- Where the face holds, the element must agree with the partial element.

open import Agda.Builtin.Nat
open import Agda.Builtin.Cubical.Sub renaming (Sub to _[_↦_])
open import ch45_cubical.ex01_path_basics

bad : (i : I) → Nat [ i ↦ (λ { (i = i1) → 0 }) ]
bad i = inS 1
