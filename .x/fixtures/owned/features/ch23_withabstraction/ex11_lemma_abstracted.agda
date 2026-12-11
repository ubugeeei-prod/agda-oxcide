-- feature: with_abstraction/generalisation
-- expect: accept
-- Only occurrences visible at abstraction time are generalised; adding the
-- lemma to the abstraction generalises its type as well.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex11_lemma_abstracted where

open import Agda.Builtin.Nat

data ⊥ : Set where

postulate
  R     : Set
  P     : Nat → Set
  f     : Nat → Nat
  lemma : ∀ n → P (f n) → R

Q : Nat → Set
Q zero    = ⊥
Q (suc n) = P (suc n)

proof : (n : Nat) → Q (f n) → R
proof n q with f n    | lemma n
proof n ()   | zero   | _
proof n q    | suc fn | lem = lem q
