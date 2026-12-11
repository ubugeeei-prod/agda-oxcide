-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_lambda where

open import Agda.Builtin.Nat

leak : .Nat → Nat
leak = λ n → n
