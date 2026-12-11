-- feature: termination_checking/type_level
-- expect: reject
-- agda-error: [TerminationIssue]
-- Type-level definitions are checked too; a looping type family would let
-- type checking itself diverge.
module ch26_termination_checking.ex22_type_level_loop where

open import Agda.Builtin.Nat

Tower : Nat → Set
Tower n = Tower (suc n) → Nat
