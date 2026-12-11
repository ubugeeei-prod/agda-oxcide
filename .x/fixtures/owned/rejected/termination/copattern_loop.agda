-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module copattern_loop where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Primitive
data ⊥ : Set where

record Pair : Set where
  field
    fst snd : ℕ
open Pair

p : ℕ → Pair
fst (p n) = snd (p n)
snd (p n) = fst (p n)
