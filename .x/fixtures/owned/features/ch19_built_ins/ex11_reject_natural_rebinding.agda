-- feature: built_ins/natural_numbers
-- expect: reject
-- agda-error: Duplicate binding for built-in thing NATURAL
module ch19_built_ins.ex11_reject_natural_rebinding where

-- A built-in can be bound only once; `Agda.Builtin.Nat` already binds
-- `NATURAL`.

open import Agda.Builtin.Nat using (Nat)

data ℕ : Set where
  zero : ℕ
  suc  : ℕ → ℕ

{-# BUILTIN NATURAL ℕ #-}
