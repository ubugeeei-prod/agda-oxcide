-- feature: built_ins/integers
-- expect: reject
-- agda-error: ℤ !=< Nat → ℤ
module ch19_built_ins.ex16_reject_integer_nullary_pos where

-- `INTEGERPOS` must be a constructor `Nat → Int`; a nullary constructor is
-- the wrong shape.

open import Agda.Builtin.Nat

data ℤ : Set where
  zeroℤ  : ℤ
  -[1+_] : Nat → ℤ

{-# BUILTIN INTEGER    ℤ     #-}
{-# BUILTIN INTEGERPOS zeroℤ #-}
