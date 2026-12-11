-- feature: lambda_abstraction/pattern lambda
-- expect: reject
-- agda-error: Incomplete pattern matching for
module ch04_lambda_abstraction.ex17_reject_incomplete_matching_lambda where

-- A pattern lambda is a function definition, so its clauses must cover
-- every input.

open import Agda.Builtin.Bool

only-true : Bool → Bool
only-true = λ { true → true }
