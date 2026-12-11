{-# OPTIONS --safe --without-K #-}
module inductivity_declared where

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A

record Chain : Set where
  inductive
  field
    next : Maybe Chain

data Node : Set
record Link : Set

data Node where
  node : Link → Node

record Link where
  inductive
  field
    target : Node

-- A record that is not recursive needs no directive.
record Pair (A B : Set) : Set where
  field
    first : A
    second : B
