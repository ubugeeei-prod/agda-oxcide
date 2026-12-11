-- feature: lambda_abstraction/lambda expressions
-- expect: reject
-- agda-error: 1 != 2 of type Nat
module ch04_lambda_abstraction.ex07_reject_different_bodies where

-- Renaming binders is harmless, but lambdas with different bodies are not
-- definitionally equal.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

different : (λ (x : Nat) → x + 1) ≡ (λ y → y + 2)
different = refl
