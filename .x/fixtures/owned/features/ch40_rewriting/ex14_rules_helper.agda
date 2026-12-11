{-# OPTIONS --rewriting #-}
-- feature: rewriting/importing
-- expect: accept
-- A module with a private rule rewriting `A` to `Nat`; the next cases
-- import it.
module ch40_rewriting.ex14_rules_helper where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  A : Set

private
  postulate
    A-nat : A ≡ Nat

{-# REWRITE A-nat #-}

a : A
a = zero
