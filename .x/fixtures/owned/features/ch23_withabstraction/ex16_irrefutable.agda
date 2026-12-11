-- feature: with_abstraction/irrefutable
-- expect: accept
-- A pattern-matching `with p ← e` is allowed when the pattern is
-- irrefutable; here the `zero` case is excluded by the proof argument.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex16_irrefutable where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Unit

data ⊥ : Set where

pred : Nat → Nat
pred zero    = zero
pred (suc n) = n

NotNull : Nat → Set
NotNull zero    = ⊥
NotNull (suc n) = ⊤

pred-correct : ∀ n (pr : NotNull n) → suc (pred n) ≡ n
pred-correct n pr with suc p ← n = refl
