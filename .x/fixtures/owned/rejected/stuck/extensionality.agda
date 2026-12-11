-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module extensionality where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

double : Nat → Nat
double n = n + n

twice : Nat → Nat
twice n = 2 * n

same : double ≡ twice
same = refl
