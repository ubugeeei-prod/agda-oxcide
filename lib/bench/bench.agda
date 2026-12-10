{-# OPTIONS --safe --without-K #-}

module bench where

open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

infixr 5 _++_

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

sum : List ℕ → ℕ
sum [] = 0
sum (x ∷ xs) = x + sum xs

length : List ℕ → ℕ
length [] = 0
length (x ∷ xs) = suc (length xs)

+-assoc : ∀ l m n → (l + m) + n ≡ l + (m + n)
+-assoc zero m n = refl
+-assoc (suc l) m n rewrite +-assoc l m n = refl

sum-++ : ∀ xs ys → sum (xs ++ ys) ≡ sum xs + sum ys
sum-++ [] ys = refl
sum-++ (x ∷ xs) ys rewrite sum-++ xs ys | +-assoc x (sum xs) (sum ys) = refl

length-++ : ∀ xs ys → length (xs ++ ys) ≡ length xs + length ys
length-++ [] ys = refl
length-++ (x ∷ xs) ys rewrite length-++ xs ys = refl

-- Each batch runs whole cycles followed by a prefix of the next cycle.
batch : (cycles : ℕ) (cycle prefix : List ℕ) → List ℕ
batch zero cycle prefix = prefix
batch (suc n) cycle prefix = cycle ++ batch n cycle prefix

checksum : ∀ n cycle prefix →
  sum (batch n cycle prefix) ≡ n * sum cycle + sum prefix
checksum zero cycle prefix = refl
checksum (suc n) cycle prefix
  rewrite sum-++ cycle (batch n cycle prefix)
        | checksum n cycle prefix
        | +-assoc (sum cycle) (n * sum cycle) (sum prefix) = refl

operations : ∀ n cycle prefix →
  length (batch n cycle prefix) ≡ n * length cycle + length prefix
operations zero cycle prefix = refl
operations (suc n) cycle prefix
  rewrite length-++ cycle (batch n cycle prefix)
        | operations n cycle prefix
        | +-assoc (length cycle) (n * length cycle) (length prefix) = refl

-- This model uses natural-number results. Native checksums use machine
-- integers, and native tests exercise the clocks and the allocation sampler.
