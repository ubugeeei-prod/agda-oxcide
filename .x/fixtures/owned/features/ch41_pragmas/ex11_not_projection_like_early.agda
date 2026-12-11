{-# OPTIONS --warning=error #-}
-- feature: pragmas/not_projection_like
-- expect: reject
-- agda-error: NotInScope
-- The function must be defined before the pragma can affect it; earlier,
-- its name is not in scope (a warning, made fatal by --warning=error).
module ch41_pragmas.ex11_not_projection_like_early where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

record P (n : Nat) : Set where
  field the-bool : Bool

open P

{-# NOT_PROJECTION_LIKE get-bool-from-p #-}

get-bool-from-p : (n : Nat) ⦃ has-p : P n ⦄ → Bool
get-bool-from-p _ ⦃ p ⦄ = p .the-bool
