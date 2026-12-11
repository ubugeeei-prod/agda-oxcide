{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: SSet != Set
module ch45_cubical.ex44_untyped_interval_binder_sort where

-- A binder whose type is found to be the interval gives the function
-- type the sort of its codomain. Partial elements live in `SSet`, so a
-- family of them is not a type in `Set`.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics

Faces : Set
Faces = ∀ i → Partial i Nat
