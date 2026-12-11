-- feature: termination_checking/terminating_pragma
-- expect: accept
-- In contrast, a TERMINATING definition is trusted and unfolds.
module ch26_termination_checking.ex16_terminating_unfolds where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

{-# TERMINATING #-}
down : Nat → Nat
down zero    = zero
down (suc n) = down (suc n)

down-zero : down zero ≡ zero
down-zero = refl
