-- feature: lambda_abstraction/lambda expressions
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex02_typed_and_untyped_binders where

-- A lambda may bind several arguments, each with an optional type
-- annotation. Both definitions have the same type.

annotated : (A : Set) (x : A) → A
annotated = λ (A : Set) (x : A) → x

bare : (A : Set) (x : A) → A
bare = λ A x → x
