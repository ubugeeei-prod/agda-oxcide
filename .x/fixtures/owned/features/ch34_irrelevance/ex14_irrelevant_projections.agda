{-# OPTIONS --irrelevant-projections #-}
-- feature: irrelevance/irrelevant_fields
-- expect: accept
-- With --irrelevant-projections, the projection exists and is itself
-- irrelevant.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex14_irrelevant_projections where

record Squash (A : Set) : Set where
  constructor squash
  field
    .unsquash : A

open Squash

.example : ∀ {A} → Squash A → A
example x = unsquash x
