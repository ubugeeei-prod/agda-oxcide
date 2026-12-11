-- feature: lossy_unification/drawbacks
-- expect: accept
-- Without the flag, the same code is accepted: `?n := 2` comes from the
-- second argument.
module ch39_lossy_unification.ex05_default_finds_solution where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

const : Nat → Nat
const zero    = 0
const (suc _) = 0

postulate
  P : Nat → Set
  h : {n : Nat} → P (const n) → n ≡ 2 → Nat

test : P (const 1) → Nat
test p = h p refl
