-- feature: literal_overloading/natural_numbers
-- expect: reject
-- agda-error: Nat != Parity
module ch18_literal_overloading.ex06_reject_fromnat_out_of_scope where

-- When the bound `fromNat` is in scope only qualified, literals keep their
-- default meaning as built-in naturals.

open import Agda.Builtin.Nat

module Parities where
  data Parity : Set where
    even odd : Parity

  fromNat : Nat → Parity
  fromNat zero          = even
  fromNat (suc zero)    = odd
  fromNat (suc (suc n)) = fromNat n

  {-# BUILTIN FROMNAT fromNat #-}

open Parities using (Parity)

nine : Parity
nine = 9
