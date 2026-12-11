-- feature: with_abstraction/generalisation
-- expect: reject
-- agda-error: [UnequalTerms]
-- Without the lemma in the abstraction, `q : P (suc fn)` no longer fits
-- `lemma n : P (f n) → R`.
module ch23_withabstraction.ex12_lemma_not_abstracted where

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
proof n q with f n
proof n ()   | zero
proof n q    | suc fn = lemma n q
