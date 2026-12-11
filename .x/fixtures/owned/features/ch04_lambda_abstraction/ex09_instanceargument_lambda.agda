-- feature: lambda_abstraction/hidden and instance binders
-- expect: accept
module ch04_lambda_abstraction.ex09_instanceargument_lambda where

-- Double curly braces bind an instance argument in a lambda, which is
-- then available to instance search in the body.

record Pointed (A : Set) : Set where
  field point : A
open Pointed {{...}}

pick : (A : Set) → {{Pointed A}} → A
pick = λ (A : Set) {{pointed-A : Pointed A}} → point
