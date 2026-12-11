-- Pinned Agda 2.8.0 rejects this module with [ProjectionIsIrrelevant].

module irrelevant_projection where

open import Agda.Builtin.Nat

record Hidden : Set where
  field
    .secret : Nat

reveal : Hidden → Nat
reveal h = Hidden.secret h
