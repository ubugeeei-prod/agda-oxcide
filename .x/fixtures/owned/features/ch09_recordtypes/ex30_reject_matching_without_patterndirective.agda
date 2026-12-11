-- feature: recordtypes/inductive records
-- expect: reject
-- agda-error: Pattern matching on no-eta record type HereditaryList
module ch09_recordtypes.ex30_reject_matching_without_patterndirective where

-- Without η-equality and without the `pattern` directive, matching on an
-- inductive record is not allowed.

open import Agda.Builtin.List

record HereditaryList : Set where
  inductive
  no-eta-equality
  field sublists : List HereditaryList

pred : HereditaryList → List HereditaryList
pred record { sublists = ts } = ts
