-- feature: pattern_synonyms/definition
-- expect: reject
-- agda-error: The constructor suc expects 1 arguments (including hidden ones),
module ch17_patternsynonyms.ex03_reject_ill_typed_expansion where

-- The expansion is type checked where the synonym is used; here `suc`
-- receives two arguments.

open import Agda.Builtin.Nat

pattern twoArgs a b = suc a b

f : Nat → Nat
f (twoArgs a b) = a
f zero          = zero
