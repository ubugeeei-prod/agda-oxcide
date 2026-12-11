-- feature: recordtypes/constructing record values
-- expect: reject
-- agda-error: Unsolved metas at the following locations:
-- note: Agda 2.8.0 turns the missing field into an unsolved metavariable rather than reporting it by name.
module ch09_recordtypes.ex12_reject_missing_fieldvalue where

-- A record expression must give every field.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

partial : Pair Nat Nat
partial = record { fst = 1 }
