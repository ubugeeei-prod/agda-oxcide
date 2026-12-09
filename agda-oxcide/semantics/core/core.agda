{-# OPTIONS --safe --without-K #-}

module core where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Universe levels are kept as a maximum of offsets. The kernel's normal form
-- relies on these laws of ⊔ over ℕ, the closed fragment of the level algebra.
infixl 6 _⊔_

_⊔_ : ℕ → ℕ → ℕ
zero ⊔ n = n
suc m ⊔ zero = suc m
suc m ⊔ suc n = suc (m ⊔ n)

cong : ∀ {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

-- Merging an atom with itself keeps one copy.
⊔-idem : ∀ n → n ⊔ n ≡ n
⊔-idem zero = refl
⊔-idem (suc n) = cong suc (⊔-idem n)

-- The order in which atoms are inserted does not matter.
⊔-comm : ∀ m n → m ⊔ n ≡ n ⊔ m
⊔-comm zero zero = refl
⊔-comm zero (suc n) = refl
⊔-comm (suc m) zero = refl
⊔-comm (suc m) (suc n) = cong suc (⊔-comm m n)

⊔-assoc : ∀ a b c → (a ⊔ b) ⊔ c ≡ a ⊔ (b ⊔ c)
⊔-assoc zero b c = refl
⊔-assoc (suc a) zero c = refl
⊔-assoc (suc a) (suc b) zero = refl
⊔-assoc (suc a) (suc b) (suc c) = cong suc (⊔-assoc a b c)

-- A successor shifts every component of a maximum.
suc-distrib-⊔ : ∀ m n → suc (m ⊔ n) ≡ suc m ⊔ suc n
suc-distrib-⊔ m n = refl

-- A constant that does not exceed an atom's offset is absorbed, so the
-- normal form drops it.
⊔-absorb : ∀ c j → c ⊔ (c + j) ≡ c + j
⊔-absorb zero j = refl
⊔-absorb (suc c) j = cong suc (⊔-absorb c j)

-- These laws cover closed levels only. They do not establish that the native
-- evaluator, conversion checker, or metavariable solver refine a
-- specification of Agda's type theory.
