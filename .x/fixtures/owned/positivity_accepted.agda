{-# OPTIONS --safe --without-K #-}
module positivity_accepted where

data ⊥ : Set where

data Nat : Set where
  zero : Nat
  suc : Nat → Nat

data List (A : Set) : Set where
  [] : List A
  _∷_ : A → List A → List A

-- Mutual datatypes that occur in each other strictly positively.
data Even : Set
data Odd : Set

data Even where
  even-zero : Even
  even-suc : Odd → Even

data Odd where
  odd-suc : Even → Odd

mutual
  data Tree : Set where
    node : Forest → Tree

  data Forest : Set where
    leaf : Forest
    grow : Tree → Forest → Forest

  -- A function of the group may use the datatypes freely.
  size : Tree → Nat
  size (node forest) = suc (sizes forest)

  sizes : Forest → Nat
  sizes leaf = zero
  sizes (grow tree forest) = sizes forest

-- Nesting through a strictly positive parameter.
data Rose : Set where
  rose : List Rose → Rose

-- A negative occurrence that is not on a cycle is harmless.
data Ask : Set
data Answer : Set

data Ask where
  ask : (Answer → ⊥) → Ask

data Answer where
  answer : Nat → Answer

-- A record and a datatype of one group, both strictly positive.
data Expr : Set
record Bind : Set

data Expr where
  var : Nat → Expr
  lam : Bind → Expr

record Bind where
  inductive
  field
    body : Expr
    scope : Nat → Expr
