-- feature: pattern_synonyms/refolding
-- expect: reject
-- agda-error: ss n != n of type N
module ch17_patternsynonyms.ex12_reject_refolded_display where

-- Each synonym declares a DISPLAY form, so the error message for this
-- false equation prints `s (s n)` refolded as `ss n`.

open import Agda.Builtin.Equality

data N : Set where
  z : N
  s : N → N

pattern ss x = s (s x)

bad : (n : N) → s (s n) ≡ n
bad n = refl
