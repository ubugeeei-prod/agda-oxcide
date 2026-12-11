-- feature: datatypes/simple datatypes
-- expect: reject
-- agda-error: The target of a constructor must be the datatype applied to its
module ch08_datatypes.ex06_reject_foreign_target_type where

-- A constructor's type must end in the datatype being defined.

open import Agda.Builtin.Nat

data Wrong : Set where
  wrong : Nat → Nat
