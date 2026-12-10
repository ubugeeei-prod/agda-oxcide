{-# OPTIONS --safe --without-K #-}

module cranelift where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)

-- The command buffer reserves space before publishing an instruction. The
-- model records remaining capacity rather than assuming allocation succeeds.
reserve : Nat → Nat → Maybe Nat
reserve remaining zero = just remaining
reserve zero (suc requested) = nothing
reserve (suc remaining) (suc requested) = reserve remaining requested

exact-capacity : ∀ n → reserve n n ≡ just zero
exact-capacity zero = refl
exact-capacity (suc n) = exact-capacity n

over-capacity : ∀ n → reserve n (suc n) ≡ nothing
over-capacity zero = refl
over-capacity (suc n) = over-capacity n

choose : ∀ {A : Set} → Bool → A → A → A
choose true yes no = yes
choose false yes no = no

branch-true : ∀ {A : Set} (yes no : A) → choose true yes no ≡ yes
branch-true yes no = refl

branch-false : ∀ {A : Set} (yes no : A) → choose false yes no ≡ no
branch-false yes no = refl

-- These laws cover the reservation and branch model. Colocated executable
-- tests exercise the actual builder, verifier, JIT, object output, and domain
-- ownership. Neither proves refinement of OxCaml, C, Rust, or machine code.
