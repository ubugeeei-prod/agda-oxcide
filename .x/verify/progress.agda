{-# OPTIONS --safe --without-K #-}

module progress where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Bool using (Bool; true; false)

data Color : Set where
  auto always never : Color

enabled : Color → Bool → Bool → Bool → Bool
enabled always terminal no-color dumb = true
enabled never terminal no-color dumb = false
enabled auto false no-color dumb = false
enabled auto true true dumb = false
enabled auto true false dumb = not dumb
  where
  not : Bool → Bool
  not true = false
  not false = true

pipe-plain : ∀ no-color dumb → enabled auto false no-color dumb ≡ false
pipe-plain no-color dumb = refl

forced-color : ∀ terminal no-color dumb → enabled always terminal no-color dumb ≡ true
forced-color terminal no-color dumb = refl

forced-plain : ∀ terminal no-color dumb → enabled never terminal no-color dumb ≡ false
forced-plain terminal no-color dumb = refl

-- A live view summarizes passed suites; it never decides a command's status.
total : List Nat → Nat
total [] = zero
total (tests ∷ rest) = tests + total rest

append : List Nat → List Nat → List Nat
append [] right = right
append (x ∷ rest) right = x ∷ append rest right

empty : total [] ≡ zero
empty = refl

singleton : ∀ tests → total (tests ∷ []) ≡ tests + zero
singleton tests = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

+-assoc : ∀ x y z → (x + y) + z ≡ x + (y + z)
+-assoc zero y z = refl
+-assoc (suc x) y z rewrite +-assoc x y z = refl

-- Observing another completed batch neither loses nor repeats its cases.
total-append : ∀ left right → total (append left right) ≡ total left + total right
total-append [] right = refl
total-append (tests ∷ rest) right rewrite total-append rest right =
  sym (+-assoc tests (total rest) (total right))

-- Process statuses and complete logs are preserved by the owned subprocess
-- capture. Native tests cover split chunks, live delivery, and compact views.
