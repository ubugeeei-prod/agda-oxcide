{-# OPTIONS --rewriting --confluence-check #-}
-- feature: rewriting/confluence_check
-- expect: accept
-- Adding the rule for the overlap `zero ⊕ zero` restores confluence.
module ch40_rewriting.ex10_confluence_joined where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  _⊕_    : Nat → Nat → Nat
  zero⊕  : (n : Nat) → zero ⊕ n ≡ n
  ⊕zero  : (m : Nat) → m ⊕ zero ≡ m
  z⊕z    : zero ⊕ zero ≡ zero

{-# REWRITE z⊕z zero⊕ ⊕zero #-}
