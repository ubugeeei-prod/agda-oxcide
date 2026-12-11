{-# OPTIONS --safe --without-K #-}

module scoped_helpers where

-- A where block on a with clause scopes over its with-expressions and sees
-- the clause's variables. Pinned Agda 2.8.0 accepts this module.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

successor : Nat → Nat
successor n with g n
  where
  g : Nat → Nat
  g m = suc m
... | zero = zero
... | suc m = m

_ : successor 3 ≡ 3
_ = refl

-- The block uses the clause's variable k in a with-expression.
added : Nat → Nat → Nat
added n k with sum
  where
  sum : Nat
  sum = n + k
... | zero = 0
... | suc m = m

_ : added 2 3 ≡ 4
_ = refl

-- Two with-expressions share the block, and a with-clause below may start
-- its own where block.
both : Nat → Nat → Nat
both n k with double n | double k
  where
  double : Nat → Nat
  double m = m + m
... | zero | b = b
... | suc a | b = total
  where
  total : Nat
  total = a + b

_ : both 1 2 ≡ 5
_ = refl
