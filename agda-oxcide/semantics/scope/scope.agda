{-# OPTIONS --safe --without-K #-}

module scope where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A : Set

-- A scope is a list of bindings, newest first. Names are numbers here; the
-- implementation keys a balanced map by spelling.
record Binding (A : Set) : Set where
  constructor _↦_
  field
    name : ℕ
    entity : A

Scope : Set → Set
Scope A = List (Binding A)

infixr 5 _,_↦_

_,_↦_ : Scope A → ℕ → A → Scope A
Γ , k ↦ v = (k ↦ v) ∷ Γ

_⟨_⟩ : Scope A → ℕ → Maybe A
[] ⟨ k ⟩ = nothing
((k′ ↦ v) ∷ Γ) ⟨ k ⟩ with k == k′
... | true = just v
... | false = Γ ⟨ k ⟩

remove : ℕ → Scope A → Scope A
remove k [] = []
remove k ((k′ ↦ v) ∷ Γ) with k == k′
... | true = remove k Γ
... | false = (k′ ↦ v) ∷ remove k Γ

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- A new binding is found.
bound : ∀ (Γ : Scope A) k v → (Γ , k ↦ v) ⟨ k ⟩ ≡ just v
bound Γ k v rewrite ==-refl k = refl

-- A later binding shadows an earlier one of the same name.
shadow : ∀ (Γ : Scope A) k v w → ((Γ , k ↦ w) , k ↦ v) ⟨ k ⟩ ≡ just v
shadow Γ k v w = bound (Γ , k ↦ w) k v

-- Binding one name does not change another.
frame : ∀ (Γ : Scope A) k k′ v → (k == k′) ≡ false →
  (Γ , k′ ↦ v) ⟨ k ⟩ ≡ Γ ⟨ k ⟩
frame Γ k k′ v k≢k′ rewrite k≢k′ = refl

-- A removed name is unbound, however often it was bound.
removed : ∀ (Γ : Scope A) k → remove k Γ ⟨ k ⟩ ≡ nothing
removed [] k = refl
removed ((k′ ↦ v) ∷ Γ) k with k == k′ in eq
... | true = removed Γ k
... | false rewrite eq = removed Γ k

-- Removing one name does not change another.
remove-frame : ∀ (Γ : Scope A) k k′ → (k == k′) ≡ false →
  remove k′ Γ ⟨ k ⟩ ≡ Γ ⟨ k ⟩
remove-frame [] k k′ k≢k′ = refl
remove-frame ((k″ ↦ v) ∷ Γ) k k′ k≢k′ with k′ == k″ in eq′ | k == k″ in eq
... | true | true = absurd (==-trans k k″ k′ eq (==-sym k′ k″ eq′)) k≢k′
  where
  ==-sym : ∀ m n → (m == n) ≡ true → (n == m) ≡ true
  ==-sym zero zero p = refl
  ==-sym (suc m) (suc n) p = ==-sym m n p

  ==-trans : ∀ l m n → (l == m) ≡ true → (m == n) ≡ true → (l == n) ≡ true
  ==-trans zero zero zero p q = refl
  ==-trans (suc l) (suc m) (suc n) p q = ==-trans l m n p q

  absurd : ∀ {B : Set} {b : Bool} → b ≡ true → b ≡ false → B
  absurd refl ()
... | true | false = remove-frame Γ k k′ k≢k′
... | false | true rewrite eq = refl
... | false | false rewrite eq = remove-frame Γ k k′ k≢k′

-- Nested modules, fixities, and the index from name parts to operators are
-- covered by the executable cases, not by these laws.
