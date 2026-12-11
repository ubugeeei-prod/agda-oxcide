{-# OPTIONS --rewriting --warning=error #-}
-- feature: rewriting/general_shape
-- expect: reject
-- agda-error: RewriteVariablesNotBoundByLHS
-- Every variable of the rule must occur in a pattern position of the
-- left-hand side.
-- note: Agda reports an illegal rule as a warning; --warning=error makes
-- note: it fatal.
module ch40_rewriting.ex06_unbound_rhs_name where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  f   : Nat → Nat
  any : (m n : Nat) → f m ≡ n

{-# REWRITE any #-}
