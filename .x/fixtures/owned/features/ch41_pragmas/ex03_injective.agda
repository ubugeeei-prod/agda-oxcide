-- feature: pragmas/injective
-- expect: accept
-- INJECTIVE lets the pattern-matching unifier treat a type former as
-- injective.
-- note: adapted from the Agda user manual (pragmas), MIT license
module ch41_pragmas.ex03_injective where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data Fin : Nat → Set where
  zero : {n : Nat} → Fin (suc n)
  suc  : {n : Nat} → Fin n → Fin (suc n)

{-# INJECTIVE Fin #-}

Fin-injective : {m n : Nat} → Fin m ≡ Fin n → m ≡ n
Fin-injective refl = refl
