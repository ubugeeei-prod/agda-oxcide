-- feature: termination_checking/non_terminating_pragma
-- expect: accept
-- NON_TERMINATING accepts the definition without the check, but the
-- definition does not reduce during type checking.
module ch26_termination_checking.ex14_non_terminating_pragma where

open import Agda.Builtin.Nat

{-# NON_TERMINATING #-}
forever : Nat → Nat
forever n = forever (suc n)
