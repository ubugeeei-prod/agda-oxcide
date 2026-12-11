-- feature: positivity_checking/through_parameters
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- A type former that uses its parameter negatively makes any occurrence
-- under it negative.
module ch27_positivity_checking.ex07_through_parameter_negative where

data ⊥ : Set where

data Neg (A : Set) : Set where
  neg : (A → ⊥) → Neg A

data Bad : Set where
  bad : Neg Bad → Bad

unbad : Bad → ⊥
unbad (bad (neg f)) = f (bad (neg f))

absurd : ⊥
absurd = unbad (bad (neg unbad))
