-- feature: copatterns/coverage
-- expect: reject
-- agda-error: [CoverageIssue]
-- Every field needs a clause.
module ch24_copatterns.ex08_missing_projection where

open import Agda.Builtin.Nat
open import ch24_copatterns.ex01_enumeration using (Enumeration; start; forward; backward)

enum-Nat : Enumeration Nat
start   enum-Nat = 0
forward enum-Nat n = suc n
