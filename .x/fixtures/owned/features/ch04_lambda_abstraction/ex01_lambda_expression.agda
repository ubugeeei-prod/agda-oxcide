-- feature: lambda_abstraction/lambda expressions
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex01_lambda_expression where

-- An anonymous function is written `\x → u` or `λ x → u`. Without a
-- signature the binder's type is inferred from the body.

open import Agda.Builtin.Nat

double = \x → x + x

double′ : Nat → Nat
double′ = λ x → x + x
