-- feature: recordtypes/building records from modules
-- expect: reject
-- agda-error: Ambiguity: the field x appears in the following modules:
module ch09_recordtypes.ex16_reject_fieldvalue_from_two_modules where

-- A field provided by more than one module is ambiguous.

open import Agda.Builtin.Nat

record R : Set where
  field
    x : Nat

module A where
  x = 1

module B where
  x = 2

r : R
r = record { A ; B }
