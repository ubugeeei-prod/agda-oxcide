{-# OPTIONS --safe --without-K #-}

module unicode_tables where

open import Agda.Builtin.Nat using () renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Decode an entry from a page descriptor and a column within the page.
lookup : {A : Set} → (ℕ → ℕ) → (ℕ → ℕ → A) → ℕ → ℕ → A
lookup select table page column = table (select page) column

same-page : {A : Set} (select : ℕ → ℕ) (table : ℕ → ℕ → A)
          → ∀ first second → select first ≡ select second → ∀ column
          → lookup select table first column ≡ lookup select table second column
same-page select table first second shared column rewrite shared = refl

-- If every selected descriptor holds its original page, interning leaves
-- each decoded entry unchanged.
shared-lookup : {A : Set} (original : ℕ → ℕ → A)
              → (select : ℕ → ℕ) → (table : ℕ → ℕ → A)
              → (∀ page column → table (select page) column ≡ original page column)
              → ∀ page column → lookup select table page column ≡ original page column
shared-lookup original select table agrees page column = agrees page column
