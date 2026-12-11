-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module unsolved_implicit where

open import Agda.Builtin.Nat

const : {A : Set} → Nat → Nat
const n = n

ambiguous : Nat
ambiguous = const 0
