{-# OPTIONS --safe --without-K #-}

module solve where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The synthetic solver input contains exactly the variables in its context.
context : Nat → List Nat
context zero = []
context (suc size) = size ∷ context size

length : ∀ {A : Set} → List A → Nat
length [] = zero
length (_ ∷ rest) = suc (length rest)

complete-context : ∀ size → length (context size) ≡ size
complete-context zero = refl
complete-context (suc size) rewrite complete-context size = refl

snoc : List Nat → Nat → List Nat
snoc [] x = x ∷ []
snoc (y ∷ ys) x = y ∷ snoc ys x

snoc-length : ∀ xs x → length (snoc xs x) ≡ suc (length xs)
snoc-length [] x = refl
snoc-length (y ∷ ys) x rewrite snoc-length ys x = refl

reverse : List Nat → List Nat
reverse [] = []
reverse (x ∷ xs) = snoc (reverse xs) x

reverse-length : ∀ xs → length (reverse xs) ≡ length xs
reverse-length [] = refl
reverse-length (x ∷ xs) rewrite snoc-length (reverse xs) x | reverse-length xs = refl

permuted-context : ∀ size → length (reverse (context size)) ≡ size
permuted-context size rewrite reverse-length (context size) | complete-context size = refl

-- Every measured operation expects one installed, structurally checked
-- solution. Batch checksums do not stand in for the native solution check.
checksum : Nat → Nat
checksum zero = zero
checksum (suc iterations) = suc (checksum iterations)

checksum-correct : ∀ iterations → checksum iterations ≡ iterations
checksum-correct zero = refl
checksum-correct (suc iterations) rewrite checksum-correct iterations = refl
