-- feature: function_definitions/absurd patterns
-- expect: accept
-- note: The manual says the right-hand side must be omitted; Agda 2.8.0 reports the AbsurdPatternRequiresAbsentRHS warning and accepts the module.
module ch07_function_definitions.ex14_absurdpattern_right_hand_side_warning where

-- A clause with an absurd pattern should omit its right-hand side. Agda
-- ignores a right-hand side given anyway and only warns about it.

open import Agda.Builtin.Nat

data Even : Nat → Set where
  even-zero  : Even zero
  even-plus2 : {n : Nat} → Even n → Even (suc (suc n))

one-not-even : Even 1 → Nat
one-not-even () = zero
