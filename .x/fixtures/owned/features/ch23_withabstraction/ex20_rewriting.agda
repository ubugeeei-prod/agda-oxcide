-- feature: with_abstraction/rewrite
-- expect: accept
-- `rewrite eq` abstracts the left side of `eq` and matches `eq` against
-- `refl`; a with-abstraction may follow it.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex20_rewriting where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

postulate
  plus-commute : (a b : Nat) → a + b ≡ b + a
  P T : Nat → Set

thm : (a b : Nat) → P (a + b) → P (b + a)
thm a b t rewrite plus-commute a b = t

isEven : Nat → Bool
isEven zero          = true
isEven (suc zero)    = false
isEven (suc (suc n)) = isEven n

thm₁ : (a b : Nat) → T (a + b) → T (b + a)
thm₁ a b t rewrite plus-commute a b with isEven a
thm₁ a b t | true  = t
thm₁ a b t | false = t
