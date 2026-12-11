{-# OPTIONS --rewriting --local-confluence-check #-}
-- feature: rewriting/confluence_check
-- expect: accept
-- --local-confluence-check checks only local confluence; the joinable
-- overlap is accepted.
module ch40_rewriting.ex11_local_confluence where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

postulate
  _⊕_    : Nat → Nat → Nat
  zero⊕  : (n : Nat) → zero ⊕ n ≡ n
  ⊕zero  : (m : Nat) → m ⊕ zero ≡ m

{-# REWRITE zero⊕ ⊕zero #-}
