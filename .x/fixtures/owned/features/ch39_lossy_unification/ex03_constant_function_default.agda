-- feature: lossy_unification/drawbacks
-- expect: reject
-- agda-error: [UnsolvedMetaVariables]
-- Without the heuristic, both sides reduce to `P 0` and `?n` stays
-- unsolved.
module ch39_lossy_unification.ex03_constant_function_default where

open import Agda.Builtin.Nat

const : Nat → Nat
const zero    = 0
const (suc _) = 0

postulate
  P : Nat → Set
  g : {n : Nat} → P (const n) → Nat

test : P (const 1) → Nat
test p = g p
