-- feature: pattern_synonyms/definition
-- expect: reject
-- agda-error: Repeated variables in pattern: x
module ch17_patternsynonyms.ex05_reject_repeated_binder where

-- The right-hand side is a pattern, so it must be linear.

open import Agda.Builtin.Nat

data Pair : Set where
  pair : Nat → Nat → Pair

pattern dup x = pair x x
