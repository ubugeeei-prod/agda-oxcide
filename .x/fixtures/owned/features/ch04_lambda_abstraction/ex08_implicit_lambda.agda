-- feature: lambda_abstraction/hidden and instance binders
-- expect: accept
module ch04_lambda_abstraction.ex08_implicit_lambda where

-- Curly braces bind an implicit argument in a lambda. Without a signature
-- the lambda's type is inferred as `{A : Set} → A → A`.

open import Agda.Builtin.Nat

identity = λ {A : Set} (x : A) → x

three : Nat
three = identity {Nat} 3
