{-# OPTIONS --safe --without-K #-}

module index_cycles where

-- Equations that unification rules out because a variable occurs strongly
-- rigidly in the other side: under constructors alone. The negative cases
-- are in rejected/unification.

open import Agda.Builtin.Nat
open import Agda.Builtin.List
open import Agda.Builtin.Equality

data ⊥ : Set where

cycle : (n : Nat) → n ≡ suc n → ⊥
cycle n ()

cycle′ : (n : Nat) → suc n ≡ n → ⊥
cycle′ n ()

-- Injectivity first gives n = suc n.
peeled : (n : Nat) → suc n ≡ suc (suc n) → ⊥
peeled n ()

pred : Nat → Nat
pred zero    = zero
pred (suc m) = m

-- One strongly rigid occurrence suffices beside a stuck one.
mixed : (n : Nat) (xs : List Nat) → xs ≡ pred n ∷ xs → ⊥
mixed n xs ()

-- The other side is reduced first: 1 + n is suc n.
reduced : (n : Nat) → n ≡ 1 + n → ⊥
reduced n ()

-- A literal is a constructor form for unification.
conflict : (n : Nat) → 0 ≡ suc n → ⊥
conflict n ()

solved : (n : Nat) → 3 ≡ suc n → n ≡ 2
solved n refl = refl
