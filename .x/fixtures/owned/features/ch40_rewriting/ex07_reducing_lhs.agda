{-# OPTIONS --rewriting --warning=error #-}
-- feature: rewriting/general_shape
-- expect: reject
-- agda-error: RewriteLHSReduces
-- The left-hand side must be neutral; `zero + n` already reduces.
-- note: Agda reports an illegal rule as a warning; --warning=error makes
-- note: it fatal.
module ch40_rewriting.ex07_reducing_lhs where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

zero+ : (n : Nat) → zero + n ≡ n
zero+ n = refl

{-# REWRITE zero+ #-}
