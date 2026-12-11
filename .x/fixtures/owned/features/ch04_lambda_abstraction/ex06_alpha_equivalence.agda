-- feature: lambda_abstraction/lambda expressions
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex06_alpha_equivalence where

-- Lambdas that differ only in the names of their binders are equal.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

alpha : (λ x → x + 1) ≡ (λ y → y + 1)
alpha = refl
