-- feature: lambda_abstraction/pattern lambda
-- expect: reject
-- agda-error: where<ERROR>
module ch04_lambda_abstraction.ex18_reject_matching_lambda_local_block where

-- Clauses of a pattern lambda cannot have their own `where` block.

open import Agda.Builtin.Bool

not : Bool → Bool
not = λ { b → helper b where helper : Bool → Bool ; helper _ = false }
