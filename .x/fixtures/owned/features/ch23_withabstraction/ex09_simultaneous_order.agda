-- feature: with_abstraction/simultaneous
-- expect: accept
-- Later terms are generalised over earlier ones: the type of the
-- commutativity proof mentions `a + b`, which is abstracted first, so
-- matching it against `refl` rewrites the type of `t`.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex09_simultaneous_order where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

postulate
  plus-commute : (a b : Nat) → a + b ≡ b + a
  P : Nat → Set

thm : (a b : Nat) → P (a + b) → P (b + a)
thm a b t with a + b | plus-commute a b
... | .(b + a) | refl = t
