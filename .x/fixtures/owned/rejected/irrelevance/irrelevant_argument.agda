-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_argument where

open import Agda.Builtin.Nat

need : Nat → Nat
need n = n

pass : .Nat → Nat
pass n = need n
