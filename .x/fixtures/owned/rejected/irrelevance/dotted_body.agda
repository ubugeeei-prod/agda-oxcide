-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module dotted_body where

-- The clauses of an irrelevant definition still cannot use an irrelevant
-- variable relevantly.

data ⊥ : Set where

.keep : .⊥ → ⊥
keep x = x
