{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_definitions
-- expect: reject
-- agda-error: Identifier spec is declared erased, so it cannot be used here
-- An erased definition cannot be used at run time.
module ch35_runtime_irrelevance.ex05_erased_definition_used where

open import Agda.Builtin.Nat

@0 spec : Nat → Nat
spec n = n

run : Nat → Nat
run = spec
