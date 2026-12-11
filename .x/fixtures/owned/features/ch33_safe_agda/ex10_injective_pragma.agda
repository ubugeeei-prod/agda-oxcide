{-# OPTIONS --safe #-}
-- feature: safe_agda/injective_pragma
-- expect: reject
-- agda-error: Cannot use INJECTIVE pragma with safe flag.
-- note: INJECTIVE can declare a non-injective function injective, which
-- note: proves ⊥.
module ch33_safe_agda.ex10_injective_pragma where

open import Agda.Builtin.Nat

const : Nat → Nat
const _ = zero

{-# INJECTIVE const #-}
