{-# OPTIONS --lossy-unification #-}
-- feature: lossy_unification/drawbacks
-- expect: reject
-- agda-error: [UnequalTerms]
-- Committing to `?n := 1` makes the later constraint `?n ≡ 2`
-- unsatisfiable, a type error that would not happen without the flag.
module ch39_lossy_unification.ex04_lossy_commits_early where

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
