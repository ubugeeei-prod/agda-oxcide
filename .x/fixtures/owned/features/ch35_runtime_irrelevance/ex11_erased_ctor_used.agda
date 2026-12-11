{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_constructors
-- expect: reject
-- agda-error: [DefinitionIsErased]
-- An erased constructor cannot be used to build a run-time value.
module ch35_runtime_irrelevance.ex11_erased_ctor_used where

open import Agda.Builtin.Nat

data Tagged : Set where
  live    : Nat → Tagged
  @0 dead : Nat → Tagged

make : Nat → Tagged
make n = dead n
