-- feature: lambda_abstraction/lambda expressions
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex04_currying where

-- A lambda with n arguments is a lambda returning a lambda with n - 1
-- arguments: functions are curried.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

curried : (λ x y → x + y) ≡ (λ x → (λ y → x + y))
curried = refl
