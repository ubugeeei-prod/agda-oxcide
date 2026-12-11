-- feature: positivity_checking/negative_occurrence
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- An occurrence in the domain of an implicit function type is also negative.
module ch27_positivity_checking.ex04_hidden_negative where

data ⊥ : Set where

data Bad : Set where
  bad : ({b : Bad} → ⊥) → Bad
