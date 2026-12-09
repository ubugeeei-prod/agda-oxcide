{-# OPTIONS --safe --without-K #-}
module nat where

data Nat : Set where
  zero : Nat
  suc : Nat → Nat

one : Nat
one = suc zero

identity : (A : Set) → A → A
identity A value = value

one-again : Nat
one-again = identity Nat one
