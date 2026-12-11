-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module rebound_natural_bottom where

-- Rebinding NATURAL would let natural literals from the primitives match as
-- constructors of another datatype, and prove false.
open import Agda.Builtin.Nat
open import Agda.Builtin.Bool
open import Agda.Builtin.Char
open import Agda.Builtin.Equality

data N : Set where
  s : N → N
  z : N

{-# BUILTIN NATURAL N #-}

data ⊥ : Set where

is-zero : Nat → Bool
is-zero zero = true
is-zero (suc _) = false

back : (n : Nat) → is-zero n ≡ true → n ≡ zero
back zero refl = refl
back (suc _) ()

absurd : primCharToNat 'a' ≡ zero → ⊥
absurd ()

bottom : ⊥
bottom = absurd (back (primCharToNat 'a') refl)
