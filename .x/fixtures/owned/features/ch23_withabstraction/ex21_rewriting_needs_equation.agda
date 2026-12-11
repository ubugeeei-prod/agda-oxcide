-- feature: with_abstraction/rewrite
-- expect: reject
-- agda-error: Cannot rewrite by equation of type Nat
-- `rewrite` needs a proof of an equation using the built-in equality type.
module ch23_withabstraction.ex21_rewriting_needs_equation where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

postulate
  P : Nat → Set

thm : (a b : Nat) → P (a + b) → P (b + a)
thm a b t rewrite a + b = t
