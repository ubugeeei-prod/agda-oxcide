-- Pinned Agda 2.8.0 rejects this module with [DefinitionIsIrrelevant].

module dotted_axiom where

-- A dotted postulate is irrelevant: using it relevantly would derive the
-- empty type.

data ⊥ : Set where

postulate
  .assume-false : (A : Set) → A

absurd : ⊥
absurd = assume-false ⊥
