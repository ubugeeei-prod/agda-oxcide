-- feature: literal_overloading/natural_numbers
-- expect: accept
module ch18_literal_overloading.ex01_fromnat_function where

-- Binding `FROMNAT` makes each natural literal `n` mean `fromNat n`. The
-- simplest binding is a plain function out of `Nat`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data Parity : Set where
  even odd : Parity

fromNat : Nat → Parity
fromNat zero          = even
fromNat (suc zero)    = odd
fromNat (suc (suc n)) = fromNat n

{-# BUILTIN FROMNAT fromNat #-}

seven : Parity
seven = 7

isOdd : seven ≡ odd
isOdd = refl
