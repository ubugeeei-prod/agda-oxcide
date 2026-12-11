-- Pinned Agda 2.8.0 rejects this module with [NotInScope].

module hidden_box where

open import seals.sealed

-- The constructors of an abstract datatype are out of scope outside it.
b : Box
b = box 0
