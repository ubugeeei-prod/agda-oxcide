-- feature: abstract_definitions/synopsis
-- expect: reject
-- agda-error: Missing type signature for abstract definition x.
module ch20_abstractdefinitions.ex07_reject_missing_signature where

-- Types of abstract definitions are never inferred, as that would leak
-- the body into the signature; every abstract definition needs a type.

open import Agda.Builtin.Nat

abstract
  x : _
  x = 0
