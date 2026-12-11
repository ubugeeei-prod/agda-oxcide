-- feature: function_types/notational conventions
-- expect: accept
-- note: adapted from the Agda user manual (function-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch03_function_types.ex11_curried_lambda_notation (A : Set) (e : A) where

-- A lambda with several binders abbreviates nested lambdas.

open import Agda.Builtin.Equality

nested : (λ (x y : A) → e) ≡ (λ (x : A) → λ (y : A) → e)
nested = refl
