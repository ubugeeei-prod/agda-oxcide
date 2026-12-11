-- feature: literal_overloading/natural_numbers
-- expect: accept
-- note: adapted from the Agda user manual (literal-overloading), MIT license
module ch18_literal_overloading.ex02_number_class where

-- Desugaring happens before implicit and instance arguments are inserted,
-- so `fromNat` can be the projection of a type class.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Number (A : Set) : Set where
  field fromNat : Nat → A

open Number {{...}} public

{-# BUILTIN FROMNAT fromNat #-}

data Bin : Set where
  zero  : Bin
  1+2*_ : Bin → Bin
  2+2*_ : Bin → Bin

binSuc : Bin → Bin
binSuc zero     = 1+2* zero
binSuc (1+2* b) = 2+2* b
binSuc (2+2* b) = 1+2* (binSuc b)

instance
  NumberNat : Number Nat
  NumberNat .Number.fromNat n = n

  NumberBin : Number Bin
  NumberBin .Number.fromNat zero    = zero
  NumberBin .Number.fromNat (suc n) = binSuc (Number.fromNat NumberBin n)

five : Bin
five = 5

asNat : Nat
asNat = 5

encoded : five ≡ 1+2* (2+2* zero)
encoded = refl
