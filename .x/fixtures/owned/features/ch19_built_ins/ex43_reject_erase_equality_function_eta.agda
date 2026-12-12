{-# OPTIONS --safe --with-K #-}
-- feature: built_ins/equality/erase_equality_function_eta
-- expect: reject
-- agda-error: primEraseEquality p != refl
module ch19_built_ins.ex43_reject_erase_equality_function_eta where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Erase

-- The first lambda contracts to _+_ 0 before the primitive compares the
-- endpoints. Its normal form still differs from the identity lambda.
functions : (p : (λ (n : Nat) → 0 + n) ≡ (λ m → m)) → primEraseEquality p ≡ refl
functions p = refl
