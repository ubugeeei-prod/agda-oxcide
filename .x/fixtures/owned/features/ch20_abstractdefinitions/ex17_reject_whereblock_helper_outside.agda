-- feature: abstract_definitions/where_blocks
-- expect: reject
-- agda-error: helper != 1 of type Nat
module ch20_abstractdefinitions.ex17_reject_whereblock_helper_outside where

-- Because a `where` helper of an abstract definition is itself abstract,
-- it does not reduce outside the block.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

abstract
  value : Nat
  value = helper
    module Helpers where
    helper : Nat
    helper = 1

open Helpers using (helper)

helperIsOne : helper ≡ 1
helperIsOne = refl
