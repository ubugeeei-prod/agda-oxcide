-- feature: pattern_synonyms/definition
-- expect: accept
-- note: adapted from the Agda user manual (pattern-synonyms), MIT license
module ch17_patternsynonyms.ex01_synonyms_on_both_sides where

-- A pattern synonym can be matched on the left of a clause and used as an
-- expression on the right.

open import Agda.Builtin.Equality

data Nat : Set where
  zero : Nat
  suc  : Nat → Nat

pattern z    = zero
pattern ss x = suc (suc x)

f : Nat → Nat
f z       = z
f (suc z) = ss z
f (ss n)  = n

three : f (ss (suc zero)) ≡ suc zero
three = refl
