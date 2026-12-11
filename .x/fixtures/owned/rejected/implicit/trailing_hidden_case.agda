-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

{-# OPTIONS --safe --without-K #-}

module trailing_hidden_case where

-- A clause of a pattern-matching lambda binds the hidden argument after
-- its pattern, as a clause of a named function does.

open import Agda.Builtin.Nat using (Nat; zero; suc)

g : Nat → {y : Nat} → Nat
g = λ { zero → λ {y} → y ; (suc n) → n }
