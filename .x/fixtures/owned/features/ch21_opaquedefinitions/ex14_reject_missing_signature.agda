-- feature: opaque_definitions/overview
-- expect: reject
-- agda-error: Missing type signature for opaque definition x.
module ch21_opaquedefinitions.ex14_reject_missing_signature where

-- Types of opaque definitions are never inferred, so a signature with an
-- underscore cannot be solved.

open import Agda.Builtin.Nat

opaque
  x : _
  x = 3
