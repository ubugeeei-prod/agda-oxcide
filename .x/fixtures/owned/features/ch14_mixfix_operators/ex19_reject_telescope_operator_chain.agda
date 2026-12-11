-- feature: mixfix_operators/operators_in_telescopes
-- expect: reject
-- agda-error: Could not parse the application a + b + c
module ch14_mixfix_operators.ex19_reject_telescope_operator_chain where

-- An operator bound in a telescope has the default fixity, and there is no
-- direct way to declare another, so a chain of it does not parse.

module _ {A : Set} (_+_ : A → A → A) where
  sum3 : A → A → A → A
  sum3 a b c = a + b + c
