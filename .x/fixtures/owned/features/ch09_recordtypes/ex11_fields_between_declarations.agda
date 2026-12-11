-- feature: recordtypes/declaring record types
-- expect: accept
module ch09_recordtypes.ex11_fields_between_declarations where

-- Fields may come in several blocks with other declarations in between,
-- and later fields may depend on earlier ones.

open import Agda.Builtin.Nat

record Sized : Set₁ where
  field
    Carrier : Set
  Pairs : Set
  Pairs = Carrier → Carrier
  field
    size : Nat
    step : Pairs
