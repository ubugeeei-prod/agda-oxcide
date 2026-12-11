-- feature: function_definitions/as-patterns
-- expect: accept
-- note: adapted from the Agda user manual (function-definitions.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch07_function_definitions.ex16_aspattern where

-- `xs@(x ∷ xs₁)` names a list while also matching it, so the whole list
-- can be passed on unchanged.

open import Agda.Builtin.Bool
open import Agda.Builtin.List

infix 0 if_then_else_

if_then_else_ : {A : Set} → Bool → A → A → A
if true  then x else y = x
if false then x else y = y

module _ {A : Set} (_<_ : A → A → Bool) where
  merge : List A → List A → List A
  merge xs [] = xs
  merge [] ys = ys
  merge xs@(x ∷ xs₁) ys@(y ∷ ys₁) =
    if x < y then x ∷ merge xs₁ ys
             else y ∷ merge xs ys₁
