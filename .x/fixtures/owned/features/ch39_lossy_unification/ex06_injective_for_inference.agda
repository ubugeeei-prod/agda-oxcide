{-# OPTIONS --no-require-unique-meta-solutions #-}
-- feature: lossy_unification/pragma
-- expect: accept
-- INJECTIVE_FOR_INFERENCE enables the heuristic for one function only.
-- The option --no-require-unique-meta-solutions must be active where the
-- function is used.
module ch39_lossy_unification.ex06_injective_for_inference where

open import Agda.Builtin.Nat

const : Nat → Nat
const zero    = 0
const (suc _) = 0

{-# INJECTIVE_FOR_INFERENCE const #-}

postulate
  P : Nat → Set
  g : {n : Nat} → P (const n) → Nat

test : P (const 1) → Nat
test p = g p
