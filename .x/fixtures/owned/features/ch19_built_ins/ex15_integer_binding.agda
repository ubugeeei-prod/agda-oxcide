-- feature: built_ins/integers
-- expect: accept
module ch19_built_ins.ex15_integer_binding where

-- `INTEGER` binds a type with a constructor for non-negative numbers
-- (`INTEGERPOS`) and one for `-n - 1` (`INTEGERNEGSUC`).

open import Agda.Builtin.Nat

data ℤ : Set where
  +_     : Nat → ℤ
  -[1+_] : Nat → ℤ

{-# BUILTIN INTEGER       ℤ      #-}
{-# BUILTIN INTEGERPOS    +_     #-}
{-# BUILTIN INTEGERNEGSUC -[1+_] #-}

postulate String : Set
{-# BUILTIN STRING String #-}

primitive
  primShowInteger : ℤ → String

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

infix 4 _≡_

minusFive : primShowInteger -[1+ 4 ] ≡ "-5"
minusFive = refl

plusSeven : primShowInteger (+ 7) ≡ "7"
plusSeven = refl
