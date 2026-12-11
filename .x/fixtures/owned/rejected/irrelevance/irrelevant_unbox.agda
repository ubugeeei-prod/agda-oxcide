-- Pinned Agda 2.8.0 rejects this module with [SplitOnIrrelevant].

module irrelevant_unbox where

open import Agda.Builtin.Nat

record Box : Set where
  constructor box
  field
    content : Nat

peek : .Box → Nat
peek (box n) = n
