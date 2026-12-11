-- feature: function_definitions/general form
-- expect: reject
-- agda-error: n != n₁ of type Nat
module ch07_function_definitions.ex06_reject_repeated_binder where

-- A variable may occur more than once on a left-hand side only if all its
-- occurrences are forced to be equal; here they are independent.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

same : Nat → Nat → Bool
same n n = true
same _ _ = false
