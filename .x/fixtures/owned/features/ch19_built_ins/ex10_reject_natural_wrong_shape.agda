-- feature: built_ins/natural_numbers
-- expect: reject
-- agda-error: The builtin NATURAL must be a datatype with 2 constructors
module ch19_built_ins.ex10_reject_natural_wrong_shape where

-- A type with an extra constructor does not have the shape of the natural
-- numbers.

data Nat : Set where
  zero : Nat
  one  : Nat
  suc  : Nat → Nat

{-# BUILTIN NATURAL Nat #-}
