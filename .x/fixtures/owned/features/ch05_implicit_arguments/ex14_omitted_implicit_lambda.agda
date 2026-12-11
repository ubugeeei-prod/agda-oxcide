-- feature: implicit_arguments/implicit lambdas
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex14_omitted_implicit_lambda where

-- When a lambda is checked against an implicit function space, the
-- implicit binder may be written or left out.

postulate
  P : ({A : Set} → A → A) → Set
  written : P (λ {A} x → x)
  omitted : P (λ x → x)
