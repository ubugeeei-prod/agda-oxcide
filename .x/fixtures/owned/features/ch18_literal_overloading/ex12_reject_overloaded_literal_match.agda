-- feature: literal_overloading/restrictions
-- expect: reject
-- agda-error: Parity
module ch18_literal_overloading.ex12_reject_overloaded_literal_match where

-- Overloading does not work in patterns: the literal `0` in a pattern is
-- still a built-in natural, not `fromNat 0`.

open import Agda.Builtin.Nat

data Parity : Set where
  even odd : Parity

fromNat : Nat → Parity
fromNat zero          = even
fromNat (suc zero)    = odd
fromNat (suc (suc n)) = fromNat n

{-# BUILTIN FROMNAT fromNat #-}

flip : Parity → Parity
flip 0 = odd
flip _ = even
