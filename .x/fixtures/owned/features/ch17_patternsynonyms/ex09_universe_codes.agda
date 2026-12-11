-- feature: pattern_synonyms/definition
-- expect: accept
module ch17_patternsynonyms.ex09_universe_codes where

-- Synonyms suit universe constructions: readable names for nested codes
-- that can be matched and built alike.

open import Agda.Builtin.Nat
open import Agda.Builtin.Bool

data Code : Set where
  base  : Bool → Code
  arrow : Code → Code → Code

pattern nat      = base true
pattern bool     = base false
pattern _⇒_ a b  = arrow a b

El : Code → Set
El nat     = Nat
El bool    = Bool
El (a ⇒ b) = El a → El b

predicate : Code
predicate = nat ⇒ bool

isZero : El predicate
isZero zero    = true
isZero (suc _) = false
