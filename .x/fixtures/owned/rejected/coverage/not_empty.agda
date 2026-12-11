-- Pinned Agda 2.8.0 rejects this module with [ShouldBeEmpty].

module not_empty where

open import Agda.Builtin.Nat

data ⊥ : Set where

wrong : Nat → ⊥
wrong ()
