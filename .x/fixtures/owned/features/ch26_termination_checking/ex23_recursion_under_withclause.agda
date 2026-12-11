-- feature: termination_checking/with_functions
-- expect: accept
-- Recursion inside a with-clause is checked against the original patterns.
module ch26_termination_checking.ex23_recursion_under_withclause where

open import Agda.Builtin.Bool
open import Agda.Builtin.List

filter : {A : Set} → (A → Bool) → List A → List A
filter p []       = []
filter p (x ∷ xs) with p x
... | true  = x ∷ filter p xs
... | false = filter p xs
