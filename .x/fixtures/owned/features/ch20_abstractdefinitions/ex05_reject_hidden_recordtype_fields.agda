-- feature: abstract_definitions/synopsis
-- expect: reject
-- agda-error: Box.content boxed != 3 of type Nat
module ch20_abstractdefinitions.ex05_reject_hidden_recordtype_fields where

-- Nor do its fields compute outside: projecting from an abstract record
-- value is stuck.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

abstract
  record Box : Set where
    constructor mk
    field content : Nat

  boxed : Box
  boxed = mk 3

opened : Box.content boxed ≡ 3
opened = refl
