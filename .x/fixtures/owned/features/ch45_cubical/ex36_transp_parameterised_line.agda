{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: reject
-- agda-error: φ x != x of type List Nat
module ch45_cubical.ex36_transp_parameterised_line where

-- A datatype with parameters is not closed: transport along a constant
-- line of `List Nat` stays stuck on a variable, so `refl` does not prove
-- that it is the identity.

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics

list : (φ : I) (x : List Nat) → transp (λ _ → List Nat) φ x ≡ x
list φ x = refl
