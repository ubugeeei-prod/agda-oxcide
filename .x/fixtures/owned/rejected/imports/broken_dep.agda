-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module broken_dep where
open import Agda.Builtin.Nat
x : Nat
x = Set
