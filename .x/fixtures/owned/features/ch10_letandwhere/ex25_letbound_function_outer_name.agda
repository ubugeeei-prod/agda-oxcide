-- feature: letandwhere/let-expressions
-- expect: accept
module ch10_letandwhere.ex25_letbound_function_outer_name where

-- A let is not recursive. Inside the clause of a let-bound function, its
-- own name still refers to what the name meant around the let.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

step : Nat → Nat
step x = suc x

twice : Nat → Nat
twice y = let step : Nat → Nat
              step z = step (step z)
          in  step y

test : twice 1 ≡ 3
test = refl
