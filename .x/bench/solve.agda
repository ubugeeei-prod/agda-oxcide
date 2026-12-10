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

-- Every measured operation expects one installed, structurally checked
-- solution. Batch checksums do not stand in for the native solution check.
checksum : Nat → Nat
checksum zero = zero
checksum (suc iterations) = suc (checksum iterations)

checksum-correct : ∀ iterations → checksum iterations ≡ iterations
checksum-correct zero = refl
checksum-correct (suc iterations) rewrite checksum-correct iterations = refl
