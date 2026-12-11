-- feature: lambda_abstraction/pattern lambda
-- expect: reject
-- agda-error: with<ERROR>
module ch04_lambda_abstraction.ex19_reject_matching_lambda_withabstraction where

-- Clauses of a pattern lambda cannot use `with` abstraction.

open import Agda.Builtin.Bool

copy : Bool → Bool
copy = λ { b with b ; ... | x → x }
