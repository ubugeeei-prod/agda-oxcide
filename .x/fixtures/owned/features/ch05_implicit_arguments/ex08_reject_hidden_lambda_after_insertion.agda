-- feature: implicit_arguments/insertion
-- expect: reject
-- agda-error: Found an implicit lambda where an explicit lambda was expected
module ch05_implicit_arguments.ex08_reject_hidden_lambda_after_insertion where

-- Because the left-hand side already binds `{A}` by insertion, the
-- right-hand side is checked against `A → A`, and a hidden lambda there
-- is rejected.

identity : {A : Set} → A → A
identity = λ {A} x → x
