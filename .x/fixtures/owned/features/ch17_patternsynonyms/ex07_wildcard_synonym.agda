-- feature: pattern_synonyms/definition
-- expect: accept
module ch17_patternsynonyms.ex07_wildcard_synonym where

-- A synonym may contain wildcards; it is then useful as a pattern.

open import Agda.Builtin.Nat
open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

pattern positive = suc _

isZero : Nat → Bool
isZero positive = false
isZero zero     = true

checked : isZero 3 ≡ false
checked = refl
