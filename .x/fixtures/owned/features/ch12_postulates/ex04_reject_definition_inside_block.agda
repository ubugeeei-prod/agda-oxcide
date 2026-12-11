-- feature: postulates/general form
-- expect: reject
-- agda-error: block can only contain type signatures, possibly
module ch12_postulates.ex04_reject_definition_inside_block where

-- A postulate block holds only type signatures, not definitions.

open import Agda.Builtin.Nat

postulate
  three : Nat
  three = 3
