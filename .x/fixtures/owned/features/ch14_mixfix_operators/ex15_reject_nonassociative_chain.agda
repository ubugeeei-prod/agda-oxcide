-- feature: mixfix_operators/associativity
-- expect: reject
-- agda-error: Could not parse the application a ⊕ b ⊕ c
module ch14_mixfix_operators.ex15_reject_nonassociative_chain where

-- An operator declared with plain `infix` cannot be chained.

postulate
  B : Set
  _⊕_ : B → B → B

infix 5 _⊕_

chain : B → B → B → B
chain a b c = a ⊕ b ⊕ c
