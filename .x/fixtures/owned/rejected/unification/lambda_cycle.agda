-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].

{-# OPTIONS --safe --without-K #-}

module lambda_cycle where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

data Tree : Set where
  leaf : Tree
  node : (Nat → Tree) → Tree

-- A lambda does not guard an occurrence: the unifier cannot show that
-- t = node (λ _ → t) has no solution, so the absurd pattern is undecided.
never : (t : Tree) → t ≡ node (λ _ → t) → ⊥
never t ()
