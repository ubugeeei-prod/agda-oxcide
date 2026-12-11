-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module partial_application_spine where

-- The recursive call needs its implicit c from Every (Agree ?c) bs =
-- Every (Agree c) bs. Upstream compares the partial applications
-- Agree ?c and Agree c by eta: it applies both to a fresh b and unfolds
-- them to F ?c ≡ F b and F c ≡ F b. F has two clauses with unknown heads,
-- so F ?c = F c waits and c stays unsolved. Comparing the arguments of
-- Agree one by one would solve ?c := c.

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)

double : Nat → Nat
double n = n + n

F : Nat → Nat
F zero = double 1
F (suc n) = double n

Agree : Nat → Nat → Set
Agree c b = F c ≡ F b

data Every (P : Nat → Set) : List Nat → Set where
  [] : Every P []
  _∷_ : ∀ {b bs} → P b → Every P bs → Every P (b ∷ bs)

data _∈_ (b : Nat) : List Nat → Set where
  here : ∀ {bs} → b ∈ (b ∷ bs)
  there : ∀ {c bs} → b ∈ bs → b ∈ (c ∷ bs)

lookup : ∀ {b c bs} → Every (Agree c) bs → b ∈ bs → Agree c b
lookup (p ∷ _) here = p
lookup (_ ∷ ps) (there m) = lookup ps m
