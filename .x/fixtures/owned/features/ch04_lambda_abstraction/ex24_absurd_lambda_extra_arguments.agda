-- feature: lambda_abstraction/absurd lambda
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex24_absurd_lambda_extra_arguments where

-- Ordinary binders may appear before the absurd pattern.

open import Agda.Builtin.Equality
open import Agda.Builtin.List

data ⊥ : Set where

cons-is-not-nil : {A : Set} (x : A) (xs : List A) → x ∷ xs ≡ [] → ⊥
cons-is-not-nil = λ x xs ()
