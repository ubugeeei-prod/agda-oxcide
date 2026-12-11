-- feature: positivity_checking/through_definitions
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- The checker looks through defined type formers: `Not Bad` unfolds to a
-- negative occurrence.
module ch27_positivity_checking.ex05_through_definition where

data ⊥ : Set where

Not : Set → Set
Not A = A → ⊥

data Bad : Set where
  bad : Not Bad → Bad

unbad : Bad → ⊥
unbad (bad f) = f (bad f)

absurd : ⊥
absurd = unbad (bad unbad)
