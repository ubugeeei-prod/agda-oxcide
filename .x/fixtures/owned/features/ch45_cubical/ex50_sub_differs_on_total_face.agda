{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: zero != u _ of type Nat
module ch45_cubical.ex50_sub_differs_on_total_face where

-- On the total face, an element must equal the partial element applied
-- to the proof of `IsOne i1`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Cubical.Sub renaming (Sub to _[_↦_])
open import ch45_cubical.ex01_path_basics

bad : (u : Partial i1 Nat) → Nat [ i1 ↦ u ]
bad u = inS 0
