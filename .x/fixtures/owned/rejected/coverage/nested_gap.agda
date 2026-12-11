-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module nested_gap where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma
data ⊥ : Set where

data Tree : Set where
  leaf : Tree
  node : Tree → Tree → Tree

f : Tree → ℕ
f leaf = 0
f (node leaf _) = 1
f (node (node _ _) leaf) = 2
