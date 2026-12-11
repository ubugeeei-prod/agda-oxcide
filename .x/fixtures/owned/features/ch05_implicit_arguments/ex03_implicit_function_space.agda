-- feature: implicit_arguments/implicit function spaces
-- expect: accept
module ch05_implicit_arguments.ex03_implicit_function_space where

-- In an implicit function space `{A : Set} → …` the argument is left out
-- of applications and inferred.

open import Agda.Builtin.Nat

id : {A : Set} → A → A
id x = x

one : Nat
one = id 1
