{-# OPTIONS --safe --without-K #-}

module edits where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

data ⊥ : Set where

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

------------------------------------------------------------------------
-- Editor positions

-- A position is a line and a column. Positions are ordered by line, then by
-- column; a selection whose end comes before its start is refused.

infix 4 _<_

data _<_ : ℕ → ℕ → Set where
  <-base : ∀ {n} → n < suc n
  <-step : ∀ {m n} → m < n → m < suc n

infix 4 _≺_

data Pos : Set where
  _,_ : (line column : ℕ) → Pos

data _≺_ : Pos → Pos → Set where
  by-line : ∀ {l₁ c₁ l₂ c₂} → l₁ < l₂ → (l₁ , c₁) ≺ (l₂ , c₂)
  by-column : ∀ {l₁ c₁ l₂ c₂} → l₁ ≡ l₂ → c₁ < c₂ → (l₁ , c₁) ≺ (l₂ , c₂)

<-trans : ∀ {l m n} → l < m → m < n → l < n
<-trans p <-base = <-step p
<-trans p (<-step q) = <-step (<-trans p q)

<-suc : ∀ {m n} → suc m < suc n → m < n
<-suc <-base = <-base
<-suc {m} {suc n} (<-step p) = <-step (<-suc p)

<-irrefl : ∀ n → ¬ (n < n)
<-irrefl (suc n) p = <-irrefl n (<-suc p)

-- No position comes before itself, so an empty selection is not reversed.
≺-irrefl : ∀ p → ¬ (p ≺ p)
≺-irrefl (l , c) (by-line l<l) = <-irrefl l l<l
≺-irrefl (l , c) (by-column same c<c) = <-irrefl c c<c

≺-trans : ∀ {p q r} → p ≺ q → q ≺ r → p ≺ r
≺-trans (by-line a) (by-line b) = by-line (<-trans a b)
≺-trans (by-line a) (by-column refl b) = by-line a
≺-trans (by-column refl a) (by-line b) = by-line b
≺-trans (by-column refl a) (by-column refl b) = by-column refl (<-trans a b)

-- Two positions are never each before the other: a range has one direction.
≺-asym : ∀ {p q} → p ≺ q → ¬ (q ≺ p)
≺-asym {p} a b = ≺-irrefl p (≺-trans a b)

------------------------------------------------------------------------
-- Which goals a selection touches

-- Offsets stand for positions here. A token occupies [a, b). A cursor at p
-- touches it when p is not before a and not after b; a non-empty selection
-- [s, e) touches it when the two intervals overlap.

infix 4 _<ᵇ_

_<ᵇ_ : ℕ → ℕ → Bool
m <ᵇ zero = false
zero <ᵇ suc n = true
suc m <ᵇ suc n = m <ᵇ n

infixr 3 _∧_
infixr 2 _∨_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

_∨_ : Bool → Bool → Bool
true ∨ b = true
false ∨ b = b

not : Bool → Bool
not true = false
not false = true

cursor : (p a b : ℕ) → Bool
cursor p a b = not (p <ᵇ a ∨ b <ᵇ p)

overlaps : (s e a b : ℕ) → Bool
overlaps s e a b = a <ᵇ e ∧ s <ᵇ b

<ᵇ-irrefl : ∀ n → (n <ᵇ n) ≡ false
<ᵇ-irrefl zero = refl
<ᵇ-irrefl (suc n) = <ᵇ-irrefl n

<ᵇ-asym : ∀ m n → (m <ᵇ n) ≡ true → (n <ᵇ m) ≡ false
<ᵇ-asym zero (suc n) p = refl
<ᵇ-asym (suc m) (suc n) p = <ᵇ-asym m n p

-- A cursor directly before a token touches it, and so does one directly
-- after: a goal is reachable from either side.
cursor-start : ∀ a b → (a <ᵇ b) ≡ true → cursor a a b ≡ true
cursor-start a b a<b rewrite <ᵇ-irrefl a | <ᵇ-asym a b a<b = refl

cursor-end : ∀ a b → (a <ᵇ b) ≡ true → cursor b a b ≡ true
cursor-end a b a<b rewrite <ᵇ-asym a b a<b | <ᵇ-irrefl b = refl

-- A cursor before the token does not touch it.
cursor-before : ∀ p a b → (p <ᵇ a) ≡ true → cursor p a b ≡ false
cursor-before p a b p<a rewrite p<a = refl

∧-comm : ∀ x y → (x ∧ y) ≡ (y ∧ x)
∧-comm true true = refl
∧-comm true false = refl
∧-comm false true = refl
∧-comm false false = refl

-- Overlap does not depend on which interval is the selection.
overlaps-sym : ∀ s e a b → overlaps s e a b ≡ overlaps a b s e
overlaps-sym s e a b = ∧-comm (a <ᵇ e) (s <ᵇ b)

-- Selecting exactly a token touches it.
overlaps-self : ∀ a b → (a <ᵇ b) ≡ true → overlaps a b a b ≡ true
overlaps-self a b a<b rewrite a<b = refl

-- A selection that ends where the token starts only meets it at a boundary
-- and does not touch it.
overlaps-meets : ∀ s a b → overlaps s a a b ≡ false
overlaps-meets s a b rewrite <ᵇ-irrefl a = refl

-- That positions are UTF-16 code units, and that an action replaces a goal
-- only with a term the checker accepted, are covered by the executable cases.
