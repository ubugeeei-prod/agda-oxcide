{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/rules
-- expect: reject
-- agda-error: [VariableIsErased]
-- An erased variable cannot be returned at run time.
module ch35_runtime_irrelevance.ex06_erased_binding_used where

open import Agda.Builtin.Nat

leak : @0 Nat → Nat
leak n = n
