-- feature: mixfix_operators/precedence
-- expect: reject
-- agda-error: Multiple fixity or syntax declarations for _⊕_
module ch14_mixfix_operators.ex17_reject_conflicting_fixities where

-- An operator has one fixity per scope; two declarations for it conflict.

postulate
  B : Set
  _⊕_ : B → B → B

infixl 5 _⊕_
infixr 6 _⊕_
