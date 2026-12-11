-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module rose_map where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.List
open import Agda.Builtin.Equality using (_≡_; refl)

data Rose : Set where
  node : List Rose → Rose

map : {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

sum : List ℕ → ℕ
sum [] = 0
sum (x ∷ xs) = x + sum xs

size : Rose → ℕ
size (node ts) = suc (sum (map size ts))
