-- feature: positivity_checking/records
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- A record parameter used negatively in a field makes an occurrence in the
-- record's argument negative.
module ch27_positivity_checking.ex09_through_wrapper where

data ⊥ : Set where

record Reader (A : Set) : Set where
  constructor reader
  field run : A → ⊥

data Bad : Set where
  bad : Reader Bad → Bad
