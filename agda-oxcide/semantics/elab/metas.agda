{-# OPTIONS --safe --without-K #-}

module metas where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A function type (x : A) → B lives in the least universe above those of A
-- and B. When an implicit argument is solved, the universe of its solution
-- must fit the universe its position demands; these are the order facts used.

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

infixl 6 _⊔_

_⊔_ : ℕ → ℕ → ℕ
zero ⊔ n = n
suc m ⊔ zero = suc m
suc m ⊔ suc n = suc (m ⊔ n)

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

-- The sort of a function type is above the sort of its domain …
domain≤ : ∀ m n → m ≤ m ⊔ n
domain≤ zero n = z≤n
domain≤ (suc m) zero = ≤-refl (suc m)
domain≤ (suc m) (suc n) = s≤s (domain≤ m n)

-- … and above the sort of its codomain …
codomain≤ : ∀ m n → n ≤ m ⊔ n
codomain≤ zero n = ≤-refl n
codomain≤ (suc m) zero = z≤n
codomain≤ (suc m) (suc n) = s≤s (codomain≤ m n)

-- … and it is the least such sort.
⊔-least : ∀ {m n k} → m ≤ k → n ≤ k → m ⊔ n ≤ k
⊔-least z≤n q = q
⊔-least (s≤s p) z≤n = s≤s p
⊔-least (s≤s p) (s≤s q) = s≤s (⊔-least p q)

-- A level that is its own least upper bound with another is above it: the
-- test used when a constructor must fit in its datatype's universe.
⊔-absorb⇒≤ : ∀ m n → m ⊔ n ≡ n → m ≤ n
⊔-absorb⇒≤ zero n p = z≤n
⊔-absorb⇒≤ (suc m) (suc n) p = s≤s (⊔-absorb⇒≤ m n (suc-injective p))
  where
  suc-injective : ∀ {a b} → suc a ≡ suc b → a ≡ b
  suc-injective refl = refl

≤⇒⊔-absorb : ∀ {m n} → m ≤ n → m ⊔ n ≡ n
≤⇒⊔-absorb z≤n = refl
≤⇒⊔-absorb (s≤s p) rewrite ≤⇒⊔-absorb p = refl

-- Levels with variables, and the obligations themselves, are covered by the
-- executable cases.
