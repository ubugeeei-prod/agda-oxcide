-- feature: with_abstraction/irrefutable
-- expect: reject
-- agda-error: [CoverageIssue]
-- Without the proof that `n` is not zero, `suc p ← n` is refutable and
-- the missing case is reported.
module ch23_withabstraction.ex17_irrefutable_refutable where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

pred : Nat → Nat
pred zero    = zero
pred (suc n) = n

pred-correct : ∀ n → suc (pred n) ≡ n
pred-correct n with suc p ← n = refl
