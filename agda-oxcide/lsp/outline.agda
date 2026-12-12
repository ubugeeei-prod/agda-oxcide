{-# OPTIONS --safe --without-K #-}

module outline where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The outline of a document is flat: one symbol per declared name, in source
-- order. A declaration names itself and may own members (the constructors of
-- a datatype, the fields of a record, the contents of a module); a keyword
-- block or an anonymous module has members but no name of its own.

data Decl : Set where
  named : (name : ℕ) (members : List Decl) → Decl
  block : (members : List Decl) → Decl

infixr 5 _++_

_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

mutual
  outline : Decl → List ℕ
  outline (named name members) = name ∷ outlines members
  outline (block members) = outlines members

  outlines : List Decl → List ℕ
  outlines [] = []
  outlines (d ∷ ds) = outline d ++ outlines ds

------------------------------------------------------------------------
-- Source order

++-assoc : ∀ {A : Set} (xs ys zs : List A) → (xs ++ ys) ++ zs ≡ xs ++ (ys ++ zs)
++-assoc [] ys zs = refl
++-assoc (x ∷ xs) ys zs rewrite ++-assoc xs ys zs = refl

-- The outline of two parts of a file is the outline of the first followed by
-- the outline of the second: no symbol moves across a declaration boundary.
outlines-++ : ∀ ds es → outlines (ds ++ es) ≡ outlines ds ++ outlines es
outlines-++ [] es = refl
outlines-++ (d ∷ ds) es
  rewrite outlines-++ ds es | ++-assoc (outline d) (outlines ds) (outlines es) = refl

-- A block is transparent: its members appear as if written in its place.
block-transparent : ∀ ds es → outlines (block ds ∷ es) ≡ outlines (ds ++ es)
block-transparent ds es rewrite outlines-++ ds es = refl

grouped : ℕ → List Decl → Decl
grouped zero ds = block ds
grouped (suc depth) ds = block (grouped depth ds ∷ [])

-- Nested instance groups preserve the order of their members and following
-- declarations.
grouped-transparent : ∀ depth ds es →
  outlines (grouped depth ds ∷ es) ≡ outlines (ds ++ es)
grouped-transparent zero ds es = block-transparent ds es
grouped-transparent (suc depth) ds es
  rewrite block-transparent (grouped depth ds ∷ []) es =
    grouped-transparent depth ds es

-- A name comes before every one of its members.
named-first : ∀ name members es →
  outlines (named name members ∷ es) ≡ name ∷ outlines (members ++ es)
named-first name members es rewrite outlines-++ members es = refl

------------------------------------------------------------------------
-- Every declared name appears exactly once

length : ∀ {A : Set} → List A → ℕ
length [] = 0
length (x ∷ xs) = suc (length xs)

mutual
  names : Decl → ℕ
  names (named name members) = suc (names* members)
  names (block members) = names* members

  names* : List Decl → ℕ
  names* [] = 0
  names* (d ∷ ds) = names d + names* ds

length-++ : ∀ {A : Set} (xs ys : List A) → length (xs ++ ys) ≡ length xs + length ys
length-++ [] ys = refl
length-++ (x ∷ xs) ys rewrite length-++ xs ys = refl

mutual
  outline-length : ∀ d → length (outline d) ≡ names d
  outline-length (named name members) rewrite outlines-length members = refl
  outline-length (block members) = outlines-length members

  outlines-length : ∀ ds → length (outlines ds) ≡ names* ds
  outlines-length [] = refl
  outlines-length (d ∷ ds)
    rewrite length-++ (outline d) (outlines ds)
          | outline-length d
          | outlines-length ds = refl

------------------------------------------------------------------------
-- A bounded outline is complete or refused, never truncated

infix 4 _≤ᵇ_

_≤ᵇ_ : ℕ → ℕ → Bool
zero ≤ᵇ n = true
suc m ≤ᵇ zero = false
suc m ≤ᵇ suc n = m ≤ᵇ n

within : Bool → List ℕ → Maybe (List ℕ)
within true symbols = just symbols
within false symbols = nothing

bounded : ℕ → List Decl → Maybe (List ℕ)
bounded limit ds = within (names* ds ≤ᵇ limit) (outlines ds)

bounded-complete : ∀ limit ds symbols →
  bounded limit ds ≡ just symbols → symbols ≡ outlines ds
bounded-complete limit ds symbols p with names* ds ≤ᵇ limit
bounded-complete limit ds .(outlines ds) refl | true = refl
bounded-complete limit ds symbols () | false

-- Symbol kinds and positions, and the byte budget for names, are covered by
-- the executable cases.
