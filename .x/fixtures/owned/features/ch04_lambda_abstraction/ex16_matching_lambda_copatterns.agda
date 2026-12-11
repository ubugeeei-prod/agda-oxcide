-- feature: lambda_abstraction/pattern lambda
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex16_matching_lambda_copatterns where

-- Pattern lambdas can define a record by copatterns, written as postfix
-- projections.

open import Agda.Builtin.Sigma

swap : {A B : Set} → Σ A (λ _ → B) → Σ B (λ _ → A)
swap = λ where
  (a , b) .fst → b
  (a , b) .snd → a
