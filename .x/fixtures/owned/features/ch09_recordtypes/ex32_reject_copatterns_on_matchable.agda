-- feature: recordtypes/inductive records
-- expect: reject
-- agda-error: Copattern matching is disabled for record Rec
module ch09_recordtypes.ex32_reject_copatterns_on_matchable where

-- Copattern definitions are not allowed for an inductive record that has
-- matching enabled without η-equality: that would break canonicity or
-- subject reduction.

open import Agda.Builtin.Nat

record Rec : Set where
  inductive
  no-eta-equality
  pattern
  constructor con
  field f : Nat
open Rec

bar : Rec
f bar = 0
