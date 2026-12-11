-- feature: function_definitions/dot patterns
-- expect: reject
-- agda-error: m + m != m * m of type Nat
module ch07_function_definitions.ex11_reject_wrong_dotpattern where

-- A dot pattern is checked: it must equal the value forced by the other
-- patterns. `m + m` is not `m * m`.

open import Agda.Builtin.Nat

data Square : Nat → Set where
  sq : (m : Nat) → Square (m * m)

root : (n : Nat) → Square n → Nat
root .(m + m) (sq m) = m
