-- feature: function_definitions/absurd patterns
-- expect: accept
module ch07_function_definitions.ex13_absurdpattern where

-- The absurd pattern `()` marks an argument for which no constructor
-- applies. The clause then has no right-hand side.

open import Agda.Builtin.Nat

data ⊥ : Set where

data Even : Nat → Set where
  even-zero  : Even zero
  even-plus2 : {n : Nat} → Even n → Even (suc (suc n))

three-not-even : Even 3 → ⊥
three-not-even (even-plus2 ())
