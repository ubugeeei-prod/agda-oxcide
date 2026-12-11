-- feature: lambda_abstraction/pattern lambda
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex15_matching_lambda_records where

-- Pattern lambdas can match on record constructors, including dependent
-- pairs.

open import Agda.Builtin.Sigma

first : {A : Set} {B : A → Set} → Σ A B → A
first = λ { (a , b) → a }

second : {A : Set} {B : A → Set} (p : Σ A B) → B (fst p)
second = λ { (a , b) → b }

swap : {A B : Set} → Σ A (λ _ → B) → Σ B (λ _ → A)
swap = λ where (a , b) → (b , a)
