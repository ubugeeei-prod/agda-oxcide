-- feature: lambda_abstraction/lambda expressions
-- expect: accept
module ch04_lambda_abstraction.ex05_eta_equality where

-- Every function is definitionally equal to its η-expansion.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

eta : (f : Nat → Nat) → f ≡ (λ x → f x)
eta f = refl
