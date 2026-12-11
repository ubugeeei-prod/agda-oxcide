{-# OPTIONS --rewriting #-}
-- feature: rewriting/general_shape
-- expect: accept
-- Rules may rewrite types: once `A` rewrites to `Nat`, `zero : A`.
module ch40_rewriting.ex05_type_rewriting where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  A     : Set
  A-nat : A ≡ Nat

{-# REWRITE A-nat #-}

a : A
a = zero
