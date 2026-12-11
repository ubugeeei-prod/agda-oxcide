-- feature: function_types/application
-- expect: reject
-- agda-error: Expression used as function but does not have function type
module ch03_function_types.ex06_reject_applying_non_function where

-- Only terms of function type can be applied.

open import Agda.Builtin.Nat

wrong : Nat
wrong = zero zero
