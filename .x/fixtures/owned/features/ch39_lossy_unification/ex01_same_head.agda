{-# OPTIONS --lossy-unification #-}
-- feature: lossy_unification/heuristic
-- expect: accept
-- `f 2 = f (1 + 1)` is solved by unifying the arguments instead of first
-- reducing both sides.
module ch39_lossy_unification.ex01_same_head where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

f : Nat → Nat
f n = 100 + n

same : f 2 ≡ f (1 + 1)
same = refl
