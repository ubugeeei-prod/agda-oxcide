-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module foreign_block where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import seals.sealed

-- An opaque block of the importer unfolds only its own definitions, though
-- it is the importer's first block as hidden's is seals.sealed's first.
opaque
  mine : Nat
  mine = 0

  leak : hidden ≡ 2
  leak = refl
