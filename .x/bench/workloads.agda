{-# OPTIONS --safe --without-K #-}

module workloads where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A scanning workload places one needle in a text and expects the scan to
-- report its position, or the length of the text when there is none. A text
-- is modelled by its marks: true where the needle is.

-- A text of n characters without a needle.
plain : ℕ → List Bool
plain zero = []
plain (suc n) = false ∷ plain n

-- A text of n characters whose only needle is at position k, if k is inside.
place : (n k : ℕ) → List Bool
place zero k = []
place (suc n) zero = true ∷ plain n
place (suc n) (suc k) = false ∷ place n k

-- The position of the first needle, or the length.
find : List Bool → ℕ
find [] = 0
find (true ∷ xs) = 0
find (false ∷ xs) = suc (find xs)

length : List Bool → ℕ
length [] = 0
length (x ∷ xs) = suc (length xs)

count : List Bool → ℕ
count [] = 0
count (true ∷ xs) = suc (count xs)
count (false ∷ xs) = count xs

------------------------------------------------------------------------
-- The inputs have the stated size

length-plain : ∀ n → length (plain n) ≡ n
length-plain zero = refl
length-plain (suc n) rewrite length-plain n = refl

length-place : ∀ n k → length (place n k) ≡ n
length-place zero k = refl
length-place (suc n) zero rewrite length-plain n = refl
length-place (suc n) (suc k) rewrite length-place n k = refl

------------------------------------------------------------------------
-- The expected result of each scenario

-- Miss: a text without a needle is scanned to its end.
find-plain : ∀ n → find (plain n) ≡ n
find-plain zero = refl
find-plain (suc n) rewrite find-plain n = refl

-- Early and late: a needle inside the text is found where it was placed,
-- however much text follows it.
find-place : ∀ k rest → find (place (suc (k + rest)) k) ≡ k
find-place zero rest = refl
find-place (suc k) rest rewrite find-place k rest = refl

-- A position at or past the end places nothing, which is again a miss.
find-outside : ∀ n k → find (place n (n + k)) ≡ n
find-outside zero k = refl
find-outside (suc n) k rewrite find-outside n k = refl

------------------------------------------------------------------------
-- There is exactly one needle

count-plain : ∀ n → count (plain n) ≡ 0
count-plain zero = refl
count-plain (suc n) = count-plain n

-- So a scan that stopped at a later occurrence could not return the expected
-- position by accident.
count-place : ∀ k rest → count (place (suc (k + rest)) k) ≡ 1
count-place zero rest rewrite count-plain rest = refl
count-place (suc k) rest = count-place k rest

-- That the scanners themselves return these positions is what the workloads
-- measure and the executable cases check; this proves only that the
-- expectations are the right ones for the generated inputs.
