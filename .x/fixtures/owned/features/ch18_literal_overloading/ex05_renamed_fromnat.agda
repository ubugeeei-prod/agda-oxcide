-- feature: literal_overloading/natural_numbers
-- expect: accept
module ch18_literal_overloading.ex05_renamed_fromnat where

-- Literals are desugared whenever the bound `fromNat` is in scope
-- unqualified, even under another name.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Parities where
  data Parity : Set where
    even odd : Parity

  fromNat : Nat → Parity
  fromNat zero          = even
  fromNat (suc zero)    = odd
  fromNat (suc (suc n)) = fromNat n

  {-# BUILTIN FROMNAT fromNat #-}

open Parities using (Parity; odd) renaming (fromNat to parityOf)

nine : Parity
nine = 9

isOdd : nine ≡ odd
isOdd = refl
