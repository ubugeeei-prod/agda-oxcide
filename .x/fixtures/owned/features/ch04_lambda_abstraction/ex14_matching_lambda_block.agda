-- feature: lambda_abstraction/pattern lambda
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex14_matching_lambda_block where

-- `λ where` introduces an indented block of clauses. A single clause may
-- follow `where` on the same line.

open import Agda.Builtin.Bool

same : Bool → Bool → Bool
same = λ where
  true  true  → true
  false false → true
  _     _     → false

not : Bool → Bool
not = λ where true → false ; false → true
