-- feature: irrelevance/restrictions
-- expect: reject
-- agda-error: Cannot pattern match against irrelevant argument of type Nat
-- Pattern matching on an irrelevant argument would let the result depend
-- on it.
module ch34_irrelevance.ex08_match_irrelevant where

open import Agda.Builtin.Nat

badMatching : Nat → .Nat → Nat
badMatching n zero    = n
badMatching n (suc m) = m
