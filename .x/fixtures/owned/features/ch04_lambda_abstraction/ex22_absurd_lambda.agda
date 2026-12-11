-- feature: lambda_abstraction/absurd lambda
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex22_absurd_lambda where

-- `λ ()` is a lambda whose only argument has no possible constructor.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data ⊥ : Set where

zero-is-not-one : 0 ≡ 1 → ⊥
zero-is-not-one = λ ()
