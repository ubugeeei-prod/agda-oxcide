-- feature: copatterns/scope
-- expect: reject
-- agda-error: [AmbiguousOverloadedProjection]
module ch24_copatterns.ex17_reject_unapplied_overloaded_projection where

-- A field of one record and the field of a given value of another record
-- share a name. Without a visible argument nothing chooses between them.

open import Agda.Builtin.Nat

record Left : Set where
  field first : Nat

record Right : Set where
  field first : Nat

open Left

postulate right : Right

open Right right

value : Nat
value = first
