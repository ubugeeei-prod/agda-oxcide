{-# OPTIONS --safe --without-K #-}
module positivity_occurrences where

-- Pinned Agda 2.8.0 accepts each block: the occurrence graph records how
-- every argument of a definition occurs, so an unused or strictly positive
-- argument does not block an occurrence.

data ⊥ : Set where

data Bool : Set where
  true false : Bool

data Nat : Set where
  zero : Nat
  suc : Nat → Nat

data List (A : Set) : Set where
  [] : List A
  _∷_ : A → List A → List A

data Box (A : Set) : Set where
  box : A → Box A

-- A parameter used nowhere is unused, so a negative argument there is
-- harmless.
data Unused (A : Set) : Set where
  unused : Unused (Unused A → Nat) → Unused A

-- A function that ignores its argument, inside the group and outside it.
Const : Set → Set
Const X = Nat

data Ignored : Set
Hidden : Set

data Ignored where
  ignored : List (Nat → Hidden) → Ignored

Hidden = Const (Box Ignored)

data Discarded : Set where
  discarded : Const (Discarded → Nat) → Discarded

-- A function outside the group that uses its argument strictly positively.
Reader : Set → Set
Reader X = Nat → X

data Read : Set where
  read : Reader Read → Read

-- A constructor type is normalised before its occurrences are read, so a
-- closed selector reduces to its positive branch.
Select : Bool → Set → Set
Select true X = X
Select false X = X → Nat

data Selected : Set where
  selected : Select true Selected → Selected

-- Mutually recursive functions keep their arguments strictly positive.
mutual
  Even : Nat → Set → Set
  Even zero X = X
  Even (suc n) X = Odd n X

  Odd : Nat → Set → Set
  Odd zero X = Nat → X
  Odd (suc n) X = Even n X

data Parity : Set where
  parity : (n : Nat) → Even n Parity → Parity
