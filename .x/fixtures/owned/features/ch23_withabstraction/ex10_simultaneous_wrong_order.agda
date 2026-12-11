-- feature: with_abstraction/simultaneous
-- expect: reject
-- agda-error: [SplitError.UnificationStuck]
-- With the terms flipped, the proof's type is not generalised, and
-- matching `refl` on `a + b ≡ b + a` gets stuck.
module ch23_withabstraction.ex10_simultaneous_wrong_order where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

postulate
  plus-commute : (a b : Nat) → a + b ≡ b + a
  P : Nat → Set

thm : (a b : Nat) → P (a + b) → P (b + a)
thm a b t with plus-commute a b | a + b
... | refl | _ = t
