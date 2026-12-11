-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

{-# OPTIONS --safe #-}

module unsolved_box where

-- Solving a metavariable of a record type by its constructor still needs
-- evidence for the record's irrelevant fields.

data ⊥ : Set where

record Box : Set where
  field
    .p : ⊥

b : Box
b = _
