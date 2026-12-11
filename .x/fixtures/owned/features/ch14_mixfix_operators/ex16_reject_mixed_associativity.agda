-- feature: mixfix_operators/associativity
-- expect: reject
-- agda-error: Could not parse the application a ⊕ b ⊗ c
module ch14_mixfix_operators.ex16_reject_mixed_associativity where

-- Left- and right-associative operators at the same level cannot be mixed
-- without parentheses.

postulate
  B : Set
  _⊕_ _⊗_ : B → B → B

infixl 5 _⊕_
infixr 5 _⊗_

mixed : B → B → B → B
mixed a b c = a ⊕ b ⊗ c
