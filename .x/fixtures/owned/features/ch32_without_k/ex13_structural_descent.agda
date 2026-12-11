{-# OPTIONS --without-K #-}
-- feature: without_k/termination
-- expect: reject
-- agda-error: [TerminationIssue]
-- note: Without K, structural descent counts only at data types. At the
-- note: type `X`, `f < wrap f` is discounted, so `noo` is rejected.
-- note: adapted from the Agda user manual (without-k), MIT license
module ch32_without_k.ex13_structural_descent where

open import Agda.Builtin.Equality

data ⊥ : Set where

data WOne : Set
FOne : Set

data WOne where
  wrap : FOne → WOne
FOne = ⊥ → WOne

postulate iso : WOne ≡ FOne

noo : (X : Set) → (WOne ≡ X) → X → ⊥
noo .WOne refl (wrap f) = noo FOne iso f
