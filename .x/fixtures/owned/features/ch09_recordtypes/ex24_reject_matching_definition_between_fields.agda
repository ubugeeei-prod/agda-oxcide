-- feature: recordtypes/record modules
-- expect: reject
-- agda-error: This declaration is illegal in a record before the last field
module ch09_recordtypes.ex24_reject_matching_definition_between_fields where

-- Only simple definitions without pattern matching may sit between
-- fields, because the constructor type must be expressible with `let`.

open import Agda.Builtin.Bool

record R : Set where
  field
    flag : Bool
  flip : Bool → Bool
  flip true  = false
  flip false = true
  field
    other : Bool
