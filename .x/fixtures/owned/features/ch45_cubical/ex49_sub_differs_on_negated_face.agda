{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: 1 != 0 of type Nat
module ch45_cubical.ex49_sub_differs_on_negated_face where

-- The path agrees with the partial element where `i = i1`, but the face
-- is `~ i`, where the path is at its other end.

open import Agda.Builtin.Nat
open import Agda.Builtin.Cubical.Sub renaming (Sub to _[_↦_])
open import ch45_cubical.ex01_path_basics

bad : (p : 1 ≡ 0) (i : I) → Nat [ ~ i ↦ (λ { (i = i0) → 0 }) ]
bad p i = inS (p i)
