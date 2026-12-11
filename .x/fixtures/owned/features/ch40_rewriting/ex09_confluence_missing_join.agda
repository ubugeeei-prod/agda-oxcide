{-# OPTIONS --rewriting --confluence-check #-}
-- feature: rewriting/confluence_check
-- expect: reject
-- agda-error: [RewriteMissingRule]
-- The rules `f zero ↦ zero` and `f x ↦ suc zero` overlap at `f zero` with
-- different results, which --confluence-check reports.
module ch40_rewriting.ex09_confluence_missing_join where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  f      : Nat → Nat
  f-zero : f zero ≡ zero
  f-any  : (x : Nat) → f x ≡ suc zero

{-# REWRITE f-zero f-any #-}
