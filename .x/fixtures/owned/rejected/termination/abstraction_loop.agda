-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module abstraction_loop where

open import Agda.Builtin.Nat

again : Nat → Nat
again n with n
... | zero  = zero
... | suc m = again n
