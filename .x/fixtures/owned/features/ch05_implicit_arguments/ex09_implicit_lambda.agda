-- feature: implicit_arguments/implicit lambdas
-- expect: accept
module ch05_implicit_arguments.ex09_implicit_lambda where

-- A lambda can bind an implicit argument, turning an explicit type
-- argument into an implicit one.

open import Agda.Builtin.Nat

id : (A : Set) → A → A
id A x = x

id′ = λ {A} → id A

one : Nat
one = id′ 1
