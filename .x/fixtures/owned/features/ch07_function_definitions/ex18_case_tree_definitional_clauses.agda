-- feature: function_definitions/case trees
-- expect: accept
module ch07_function_definitions.ex18_case_tree_definitional_clauses where

-- Definitions are compiled to case trees. `max` splits on its first
-- argument first, so the first and third clauses hold by `refl`.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

max : Nat → Nat → Nat
max zero    n       = n
max m       zero    = m
max (suc m) (suc n) = suc (max m n)

first : (n : Nat) → max zero n ≡ n
first n = refl

third : (m n : Nat) → max (suc m) (suc n) ≡ suc (max m n)
third m n = refl
