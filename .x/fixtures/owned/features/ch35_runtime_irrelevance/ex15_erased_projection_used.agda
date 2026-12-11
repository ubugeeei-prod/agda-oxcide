{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_fields
-- expect: reject
-- agda-error: [DefinitionIsErased]
-- The projection of an erased record field is an erased definition.
module ch35_runtime_irrelevance.ex15_erased_projection_used where

open import Agda.Builtin.Nat

record Tagged : Set where
  field
    value  : Nat
    @0 tag : Nat

open Tagged

get-tag : Tagged → Nat
get-tag t = tag t
