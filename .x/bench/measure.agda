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

------------------------------------------------------------------------
-- The expected checksum

-- A batch runs the inputs in a cycle: some whole cycles, then a prefix of
-- one. Its results are the cycle's results repeated, followed by the prefix.
batch : (cycles : ℕ) (cycle prefix : List ℕ) → List ℕ
batch zero cycle prefix = prefix
batch (suc n) cycle prefix = cycle ++ batch n cycle prefix

-- The checksum is checked against the number of whole cycles times the sum
-- of one cycle, plus the sum of the prefix, without replaying the batch.
checksum : ∀ n cycle prefix →
  sum (batch n cycle prefix) ≡ n * sum cycle + sum prefix
checksum zero cycle prefix = refl
checksum (suc n) cycle prefix
  rewrite sum-++ cycle (batch n cycle prefix)
        | checksum n cycle prefix
        | +-assoc (sum cycle) (n * sum cycle) (sum prefix) = refl

length-++ : ∀ xs ys → length (xs ++ ys) ≡ length xs + length ys
length-++ [] ys = refl
length-++ (x ∷ xs) ys rewrite length-++ xs ys = refl

-- The batch performs exactly the requested number of operations.
operations : ∀ n cycle prefix →
  length (batch n cycle prefix) ≡ n * length cycle + length prefix
operations zero cycle prefix = refl
operations (suc n) cycle prefix
  rewrite length-++ cycle (batch n cycle prefix)
        | operations n cycle prefix
        | +-assoc (length cycle) (n * length cycle) (length prefix) = refl

------------------------------------------------------------------------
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

-- The native tool adds machine integers; this model has unbounded naturals.
-- Timing and allocation figures are measurements and are not modelled.
