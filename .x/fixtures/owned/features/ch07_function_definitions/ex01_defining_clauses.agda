-- feature: function_definitions/introduction
-- expect: accept
module ch07_function_definitions.ex01_defining_clauses where

-- A function is a type signature followed by clauses: the function
-- applied to patterns, `=`, and a right-hand side.

open import Agda.Builtin.Bool

not : Bool → Bool
not true  = false
not false = true
