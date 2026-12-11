-- feature: positivity_checking/records
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- A record whose field mentions the record negatively is rejected just
-- like a data type.
module ch27_positivity_checking.ex08_through_own_projection where

data ⊥ : Set where

record Bad : Set where
  inductive
  constructor bad
  field run : Bad → ⊥

open Bad

absurd : ⊥
absurd = run b b
  where
    b : Bad
    b = bad (λ x → run x x)
