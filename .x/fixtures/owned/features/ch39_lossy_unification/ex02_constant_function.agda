{-# OPTIONS --lossy-unification #-}
-- feature: lossy_unification/drawbacks
-- expect: accept
-- For a constant function, `const ?n = const 1` does not determine `?n`,
-- but the heuristic commits to `?n := 1`, so the meta is solved.
module ch39_lossy_unification.ex02_constant_function where

open import Agda.Builtin.Nat

const : Nat → Nat
const zero    = 0
const (suc _) = 0

postulate
  P : Nat → Set
  g : {n : Nat} → P (const n) → Nat

test : P (const 1) → Nat
test p = g p
