-- feature: implicit_arguments/underscores
-- expect: accept
module ch05_implicit_arguments.ex01_underscore_placeholder where

-- A term the type checker can work out may be replaced by `_`. Here the
-- type argument of `id` follows from the second argument.

open import Agda.Builtin.Nat

id : (A : Set) → A → A
id A x = x

one : Nat
one = id _ 1
