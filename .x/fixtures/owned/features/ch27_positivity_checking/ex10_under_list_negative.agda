-- feature: positivity_checking/through_parameters
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- A negative occurrence stays negative when it is nested inside a
-- strictly positive type former.
module ch27_positivity_checking.ex10_under_list_negative where

open import Agda.Builtin.List

data ⊥ : Set where

data Bad : Set where
  bad : List (Bad → ⊥) → Bad
