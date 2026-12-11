{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/rules
-- expect: accept
-- An erased argument may be passed to another erased position.
module ch35_runtime_irrelevance.ex07_erased_passed_on where

open import Agda.Builtin.Nat

const : Nat → @0 Nat → Nat
const n _ = n

twice : @0 Nat → Nat → Nat
twice m n = const (const n m) m
