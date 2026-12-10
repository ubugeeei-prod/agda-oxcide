{-# OPTIONS --safe --without-K #-}

module measure where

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

-- The measurement schedule

-- Samples are taken in rounds: every selected workload once, then again.
-- Interleaving spreads drift in the machine's state over all workloads.
schedule : (runs : ℕ) (workloads : List ℕ) → List ℕ
schedule zero ws = []
schedule (suc r) ws = ws ++ schedule r ws

-- The report has one row per run and workload.
rows : ∀ r ws → length (schedule r ws) ≡ r * length ws
rows zero ws = refl
rows (suc r) ws rewrite length-++ ws (schedule r ws) | rows r ws = refl

-- Every round measures the same workloads: the total over the schedule is
-- the runs times the total of one round.
rounds : ∀ r ws → sum (schedule r ws) ≡ r * sum ws
rounds zero ws = refl
rounds (suc r) ws rewrite sum-++ ws (schedule r ws) | rounds r ws = refl
