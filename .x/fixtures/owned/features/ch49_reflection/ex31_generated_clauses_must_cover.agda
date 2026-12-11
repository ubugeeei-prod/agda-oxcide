-- feature: reflection/unquoting-declarations
-- expect: reject
-- agda-error: Incomplete pattern matching for predecessor
module ch49_reflection.ex31_generated_clauses_must_cover where

-- The clauses that `defineFun` supplies are checked as written clauses
-- are, coverage included. The successor case is missing here.

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

predecessor : Nat → Nat
unquoteDef predecessor =
  defineFun predecessor
    (clause [] (arg (arg-info visible (modality relevant quantity-ω))
                    (con (quote zero) []) ∷ [])
            (lit (nat 0))
     ∷ [])
