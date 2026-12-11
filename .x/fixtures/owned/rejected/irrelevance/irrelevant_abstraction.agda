-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_abstraction where

open import Agda.Builtin.Bool

flip : .Bool → Bool
flip b with b
... | true  = false
... | false = true
