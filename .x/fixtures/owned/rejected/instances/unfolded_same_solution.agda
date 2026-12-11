-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints]:
-- Resolve instance argument _ : C _X, candidates i0 and i1.

{-# OPTIONS --without-K #-}

module unfolded_same_solution where

-- [i1 {_X} {{_}}] unfolds to the same record as [i0], but Agda's
-- dropSameCandidates compares the candidates as applied, where [_X] is
-- still open, so neither is dropped and the goal [C _X] stays ambiguous.

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Bool using (Bool)

it : {A : Set} {{_ : A}} → A
it {{x}} = x

record C (A : Set) : Set where
  field c : A → Nat

instance
  i0 : C Bool
  i0 = record { c = λ _ → 1 }
  i1 : {X : Set} {{_ : C X}} → C Nat
  i1 = record { c = λ _ → 1 }

p0 : C Nat
p0 = it
