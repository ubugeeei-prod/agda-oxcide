-- feature: rewriting/by_example
-- expect: reject
-- agda-error: [NeedOptionRewriting]
-- REWRITE pragmas need the --rewriting option.
module ch40_rewriting.ex03_needs_rewriting_flag where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

postulate
  f    : Nat → Nat
  f-id : (n : Nat) → f n ≡ n

{-# BUILTIN REWRITE _≡_ #-}
{-# REWRITE f-id #-}
