-- feature: function_types/application
-- expect: reject
-- agda-error: Bool !=< Nat
module ch03_function_types.ex05_reject_argument_type_mismatch where

-- The argument must have the domain type of the function.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

wrong : Nat
wrong = suc true
