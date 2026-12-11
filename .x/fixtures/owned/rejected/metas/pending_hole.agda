-- Pinned Agda 2.8.0 rejects this module with [UnsolvedInteractionMetas].

module pending_hole where

open import Agda.Builtin.Nat

later : Nat → Nat
later n = {! n !}
