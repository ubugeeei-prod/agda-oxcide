{-# OPTIONS --rewriting #-}
-- feature: rewriting/advanced
-- expect: accept
-- Any relation whose last two arguments are visible can be registered as
-- the REWRITE builtin.
module ch40_rewriting.ex12_custom_relation where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

postulate
  _~_  : {A : Set} → A → A → Set
  f    : Nat → Nat
  f-id : (n : Nat) → f n ~ n

{-# BUILTIN REWRITE _~_ #-}
{-# REWRITE f-id #-}

computes : f 3 ≡ 3
computes = refl
