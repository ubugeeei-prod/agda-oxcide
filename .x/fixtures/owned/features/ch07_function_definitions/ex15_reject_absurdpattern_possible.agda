-- feature: function_definitions/absurd patterns
-- expect: reject
-- agda-error: should be empty, but the following constructor patterns are
module ch07_function_definitions.ex15_reject_absurdpattern_possible where

-- The absurd pattern is accepted only if unification fails for every
-- constructor. `Even 2` is inhabited by `even-plus2 even-zero`.

open import Agda.Builtin.Nat

data ⊥ : Set where

data Even : Nat → Set where
  even-zero  : Even zero
  even-plus2 : {n : Nat} → Even n → Even (suc (suc n))

two-not-even : Even 2 → ⊥
two-not-even ()
