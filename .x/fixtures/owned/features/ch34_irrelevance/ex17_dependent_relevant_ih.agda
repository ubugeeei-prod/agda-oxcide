-- feature: irrelevance/dependent_functions
-- expect: reject
-- agda-error: Variable a is declared irrelevant, so it cannot be used here
-- With a relevant induction hypothesis, the irrelevant field cannot be
-- passed to it.
module ch34_irrelevance.ex17_dependent_relevant_ih where

record Squash (A : Set) : Set where
  constructor squash
  field
    .unsquash : A

elim-Squash : {A : Set} (P : Squash A → Set)
              (ih : (a : A) → P (squash a)) →
              (a⁻ : Squash A) → P a⁻
elim-Squash P ih (squash a) = ih a
