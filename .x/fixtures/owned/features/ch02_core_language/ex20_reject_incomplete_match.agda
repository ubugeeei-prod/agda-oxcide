-- feature: core_language/internal syntax
-- expect: reject
-- agda-error: Incomplete pattern matching for predecessor.
module ch02_core_language.ex20_reject_incomplete_match where

-- The safety checks include coverage checking: the `zero` case is missing.

open import Agda.Builtin.Nat

predecessor : Nat → Nat
predecessor (suc n) = n
