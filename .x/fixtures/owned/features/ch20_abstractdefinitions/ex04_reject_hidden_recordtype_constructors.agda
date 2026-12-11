-- feature: abstract_definitions/synopsis
-- expect: reject
-- agda-error: Constructor mk is abstract, thus, not in scope here
module ch20_abstractdefinitions.ex04_reject_hidden_recordtype_constructors where

-- An abstract record type does not expose its constructor outside the
-- block.

open import Agda.Builtin.Nat

abstract
  record Box : Set where
    constructor mk
    field content : Nat

boxed : Box
boxed = mk 3
