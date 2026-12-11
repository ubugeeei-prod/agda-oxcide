{-# OPTIONS --irrelevant-projections #-}
-- feature: irrelevance/irrelevant_fields
-- expect: reject
-- agda-error: [DefinitionIsIrrelevant]
-- Even with the option, an irrelevant projection cannot be used in a
-- relevant definition.
module ch34_irrelevance.ex15_projection_used_relevantly where

record Squash (A : Set) : Set where
  constructor squash
  field
    .unsquash : A

open Squash

recover : ∀ {A} → Squash A → A
recover x = unsquash x
