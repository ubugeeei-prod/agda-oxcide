-- feature: lambda_abstraction/absurd lambda
-- expect: reject
-- agda-error: should be empty, but the following constructor patterns are
module ch04_lambda_abstraction.ex25_reject_absurd_lambda_inhabited where

-- The absurd pattern is only accepted if every constructor is impossible.

open import Agda.Builtin.Bool

data ⊥ : Set where

impossible : Bool → ⊥
impossible = λ ()
