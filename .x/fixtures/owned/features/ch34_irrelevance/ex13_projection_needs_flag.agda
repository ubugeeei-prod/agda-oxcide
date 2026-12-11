-- feature: irrelevance/irrelevant_fields
-- expect: reject
-- agda-error: [ProjectionIsIrrelevant]
-- Projections of irrelevant fields may only be used with the unsafe option
-- --irrelevant-projections.
module ch34_irrelevance.ex13_projection_needs_flag where

record Squash (A : Set) : Set where
  constructor squash
  field
    .unsquash : A

open Squash

.example : ∀ {A} → Squash A → A
example x = unsquash x
