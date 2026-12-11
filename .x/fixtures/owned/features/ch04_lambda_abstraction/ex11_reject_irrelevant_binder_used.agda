-- feature: lambda_abstraction/modalities
-- expect: reject
-- agda-error: is declared irrelevant, so it cannot be used here
module ch04_lambda_abstraction.ex11_reject_irrelevant_binder_used where

-- An irrelevant binder cannot be used in a relevant position.

open import Agda.Builtin.Nat

leak : .Nat → Nat
leak = λ .(n : Nat) → n
