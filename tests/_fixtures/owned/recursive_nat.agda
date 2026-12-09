{-# OPTIONS --safe --without-K #-}
module recursive_nat where

data Nat : Set where
  zero : Nat
  suc : Nat → Nat

data Bool : Set where
  true : Bool
  false : Bool

add : Nat → Nat → Nat
add (suc n) m = suc (add n m)
add zero m = m

is-zero : Nat → Bool
is-zero (suc n) = false
is-zero zero = true

family : Nat → Set
family zero = Nat
family (suc n) = family n

two : Nat
two = add (suc zero) (suc zero)
