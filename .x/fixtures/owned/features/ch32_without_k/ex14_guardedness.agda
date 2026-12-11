{-# OPTIONS --without-K --guardedness #-}
-- feature: without_k/termination
-- expect: reject
-- agda-error: [TerminationIssue]
-- Without K, guardedness is only tracked when the result type is a data or
-- record type; at the type `A` the corecursive call is not guarded.
-- note: adapted from the Agda user manual (without-k), MIT license
module ch32_without_k.ex14_guardedness where

open import Agda.Builtin.Equality
open import Agda.Builtin.Coinduction

data ⊥ : Set where

data Pandora : Set where
  C : ∞ ⊥ → Pandora

postulate foo : ⊥ ≡ Pandora

loop : (A : Set) → A ≡ Pandora → A
loop .Pandora refl = C (♯ (loop ⊥ foo))
