-- feature: irrelevance/restrictions
-- expect: reject
-- agda-error: Variable m is declared irrelevant, so it cannot be used here
-- An irrelevant variable cannot be used in a relevant position.
module ch34_irrelevance.ex05_use_relevantly where

open import Agda.Builtin.Nat

bad-plus : Nat → .Nat → Nat
bad-plus n m = m + n
