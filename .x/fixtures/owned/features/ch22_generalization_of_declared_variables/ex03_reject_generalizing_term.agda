-- feature: generalization_of_declared_variables/overview
-- expect: reject
-- agda-error: is not supported here
module ch22_generalization_of_declared_variables.ex03_reject_generalizing_term where

-- Generalization happens only in signatures and telescopes, never in the
-- body of a definition.

open import Agda.Builtin.Nat

variable
  n : Nat

f : Nat
f = n
