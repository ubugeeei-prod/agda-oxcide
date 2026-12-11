{-# OPTIONS --rewriting --warning=error #-}
-- feature: rewriting/general_shape
-- expect: reject
-- agda-error: RewriteLHSNotDefinitionOrConstructor
-- The head of the left-hand side must be a postulate, a defined function
-- or a constructor, not a variable.
-- note: Agda reports an illegal rule as a warning; --warning=error makes
-- note: it fatal.
module ch40_rewriting.ex08_bound_name_head where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  everything : (n : Nat) → n ≡ zero

{-# REWRITE everything #-}
