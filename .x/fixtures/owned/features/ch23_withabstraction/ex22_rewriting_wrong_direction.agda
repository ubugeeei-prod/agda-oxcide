-- feature: with_abstraction/rewrite
-- expect: reject
-- agda-error: [UnequalTerms]
-- Rewriting replaces the left side of the equation by the right side; the
-- symmetric equation leaves the goal unchanged here.
module ch23_withabstraction.ex22_rewriting_wrong_direction where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

postulate
  zero-right : (a : Nat) → a ≡ a + 0
  P : Nat → Set

thm : (a : Nat) → P (a + 0) → P a
thm a t rewrite zero-right a = t
