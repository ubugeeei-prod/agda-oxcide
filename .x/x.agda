{-# OPTIONS --safe --without-K #-}

module x where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Bool using (Bool; true; false)

data Environment : Set where
  system pinned : Environment

uses-nix : Environment → Bool
uses-nix system = false
uses-nix pinned = true

system-does-not-use-nix : uses-nix system ≡ false
system-does-not-use-nix = refl

data Outcome : Set where
  success : Outcome
  failure : Nat → Outcome

tasks : List Outcome → Outcome
tasks [] = success
tasks (success ∷ rest) = tasks rest
tasks (failure code ∷ rest) = failure code

-- A task sequence preserves the first child failure. Process execution and
-- argument forwarding remain native conformance obligations.
failure-preserved : (code : Nat) (rest : List Outcome) →
  tasks (failure code ∷ rest) ≡ failure code
failure-preserved code rest = refl
