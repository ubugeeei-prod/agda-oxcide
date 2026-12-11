-- feature: lambda_abstraction/absurd lambda
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex23_absurd_lambda_braces_and_block where

-- Braces and `where` are optional for absurd lambdas but still allowed.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data ⊥ : Set where

braces : 0 ≡ 1 → ⊥
braces = λ { () }

block : 0 ≡ 1 → ⊥
block = λ where ()
