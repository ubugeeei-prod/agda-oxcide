-- feature: positivity_checking/negative_occurrence
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- note: The classic false proof: a type to the left of an arrow in its own
-- note: constructor lets a non-terminating self-application inhabit ⊥.
module ch27_positivity_checking.ex02_negative_false_proof where

data ⊥ : Set where

data Bad : Set where
  bad : (Bad → ⊥) → Bad

unbad : Bad → ⊥
unbad (bad f) = f (bad f)

absurd : ⊥
absurd = unbad (bad unbad)
