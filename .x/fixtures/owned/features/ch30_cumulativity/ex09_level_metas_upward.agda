{-# OPTIONS --cumulativity #-}
-- feature: cumulativity/constraint_solving
-- expect: accept
-- A level metavariable bounded only from below is instantiated to the
-- join of its lower bounds at the end of the signature.
module ch30_cumulativity.ex09_level_metas_upward where

open import Agda.Builtin.List
open import Agda.Builtin.Nat

nats : List Nat
nats = 1 ∷ 2 ∷ []
