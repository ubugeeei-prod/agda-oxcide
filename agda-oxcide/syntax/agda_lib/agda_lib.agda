{-# OPTIONS --safe --without-K #-}

module agda_lib where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)

-- A model of how the library file that owns a module is found. The search
-- visits the module's directory and then its ancestors. Each directory is
-- modelled by the number of library files it holds.

data Outcome : Set where
  none : Outcome
  owner : ℕ → Outcome    -- found, this many directories above the start
  several : ℕ → Outcome  -- a directory with two or more library files

search : ℕ → List ℕ → Outcome
search above [] = none
search above (zero ∷ rest) = search (suc above) rest
search above (suc zero ∷ rest) = owner above
search above (suc (suc _) ∷ rest) = several above

locate : List ℕ → Outcome
locate = search zero

-- Directories without library files are skipped: empty directories below
-- the first directory with a library file only move the owner up.

data All-empty : List ℕ → Set where
  done : All-empty []
  skip : ∀ {rest} → All-empty rest → All-empty (zero ∷ rest)

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

length : List ℕ → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

_+_ : ℕ → ℕ → ℕ
zero + n = n
suc m + n = suc (m + n)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl

skip-empty : ∀ above empty rest → All-empty empty →
  search above (empty ++ rest) ≡ search (length empty + above) rest
skip-empty above [] rest done = refl
skip-empty above (zero ∷ empty) rest (skip proof)
  rewrite skip-empty (suc above) empty rest proof
        | +-suc (length empty) above = refl

-- The nearest library file wins: whatever lies further up is not visited.

nearest : ∀ empty rest → All-empty empty →
  locate (empty ++ (suc zero ∷ rest)) ≡ owner (length empty + zero)
nearest empty rest proof = skip-empty zero empty (suc zero ∷ rest) proof

-- Two library files in one directory are an error, even when an ancestor
-- has exactly one.

ambiguous : ∀ n rest → locate (suc (suc n) ∷ rest) ≡ several zero
ambiguous n rest = refl
