-- feature: recordtypes/constructing record values
-- expect: accept
-- note: Agda 2.8.0 reports the TooManyFields warning and ignores the extra assignment.
module ch09_recordtypes.ex13_unknown_fieldname_warning where

-- A record expression should only mention fields of the record type; an
-- unknown field produces a warning and is dropped.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

extra : Pair Nat Nat
extra = record { fst = 1 ; snd = 2 ; third = 3 }
