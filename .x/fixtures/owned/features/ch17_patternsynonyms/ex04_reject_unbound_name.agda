-- feature: pattern_synonyms/definition
-- expect: reject
-- agda-error: Unbound variables in pattern synonym: x
module ch17_patternsynonyms.ex04_reject_unbound_name where

-- Scope checking does happen: every variable on the right must be a
-- parameter of the synonym.

open import Agda.Builtin.Nat

pattern p = suc x
