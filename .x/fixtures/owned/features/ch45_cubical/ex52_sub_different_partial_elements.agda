{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: u _ != v _ of type Nat
module ch45_cubical.ex52_sub_different_partial_elements where

-- Two variables of `Partial φ Nat` differ on a variable face.

open import Agda.Builtin.Nat
open import Agda.Builtin.Cubical.Sub renaming (Sub to _[_↦_])
open import ch45_cubical.ex01_path_basics

bad : (φ : I) (u v : Partial φ Nat) → Nat [ φ ↦ u ] → Nat [ φ ↦ v ]
bad φ u v x = x
