-- feature: function_definitions/case trees
-- expect: reject
-- agda-error: max m zero != m of type Nat
module ch07_function_definitions.ex19_reject_non_definitional_clause where

-- The second clause of `max` does not hold definitionally: for a variable
-- `m`, `max m zero` is stuck on the split of `m`.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

max : Nat → Nat → Nat
max zero    n       = n
max m       zero    = m
max (suc m) (suc n) = suc (max m n)

second : (m : Nat) → max m zero ≡ m
second m = refl
