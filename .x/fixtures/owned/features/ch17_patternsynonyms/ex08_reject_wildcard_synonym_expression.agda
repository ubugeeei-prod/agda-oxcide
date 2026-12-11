-- feature: pattern_synonyms/definition
-- expect: reject
-- agda-error: Unsolved metas at the following locations:
module ch17_patternsynonyms.ex08_reject_wildcard_synonym_expression where

-- As an expression, a wildcard in the synonym becomes an unknown term that
-- nothing determines.

open import Agda.Builtin.Nat

pattern positive = suc _

some : Nat
some = positive
