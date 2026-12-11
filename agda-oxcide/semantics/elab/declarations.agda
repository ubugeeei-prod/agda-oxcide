{-# OPTIONS --safe --without-K #-}

module declarations where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

module LambdaOperands where
  module Boxes where
    data Box : Set where
      ⌞_⌟ : ℕ → Box

  keep-first : ℕ → {extra : ℕ} → Boxes.Box → Boxes.Box → ℕ
  keep-first = λ where p {extra = n} Boxes.⌞ m ⌟ Boxes.⌞ k ⌟ → p + n + m

  separate : ∀ p n m k →
    keep-first p {extra = n} (Boxes.⌞ m ⌟) (Boxes.⌞ k ⌟) ≡ p + n + m
  separate p n m k = refl

  unbox : Boxes.Box → ℕ
  unbox = λ { Boxes.⌞ n ⌟ → n }

  unboxed : ∀ n → unbox (Boxes.⌞ n ⌟) ≡ n
  unboxed n = refl

-- An opened module application exposes two views of the same application.
-- The opening may rename a member or leave it out, while qualified paths
-- still refer to the applied module's original members.
module Input (n : ℕ) where
  value : ℕ
  value = n

  next : ℕ
  next = suc n

module Opening where
  open module Applied = Input 2 public using () renaming (value to selected)

qualified-next : Opening.Applied.next ≡ 3
qualified-next = refl

selected-value : Opening.selected ≡ Opening.Applied.value
selected-value = refl

-- The helper uses the clause's argument in the body. From outside the
-- clause the same argument becomes a parameter of the named module.
increment : ℕ → ℕ
increment n = next
  module Capture where
    next : ℕ
    next = suc n

captured-next : ∀ n → Capture.next n ≡ increment n
captured-next n = refl

-- In a mutual block every signature is declared before any body is checked.
-- A block is a list of declarations, true for a signature.

size : List Bool → ℕ
size [] = 0
size (_ ∷ ds) = suc (size ds)

signatures : List Bool → List Bool
signatures [] = []
signatures (true ∷ ds) = true ∷ signatures ds
signatures (false ∷ ds) = signatures ds

bodies : List Bool → List Bool
bodies [] = []
bodies (true ∷ ds) = bodies ds
bodies (false ∷ ds) = false ∷ bodies ds

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl

-- The two phases together visit every declaration exactly once.
phases-cover : ∀ ds → size (signatures ds) + size (bodies ds) ≡ size ds
phases-cover [] = refl
phases-cover (true ∷ ds) rewrite phases-cover ds = refl
phases-cover (false ∷ ds)
  rewrite +-suc (size (signatures ds)) (size (bodies ds)) | phases-cover ds = refl

infixr 6 _∧_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

not : Bool → Bool
not true = false
not false = true

all : (Bool → Bool) → List Bool → Bool
all p [] = true
all p (d ∷ ds) = p d ∧ all p ds

-- The first phase sees only signatures and the second only bodies.
signatures-only : ∀ ds → all (λ d → d) (signatures ds) ≡ true
signatures-only [] = refl
signatures-only (true ∷ ds) = signatures-only ds
signatures-only (false ∷ ds) = signatures-only ds

bodies-only : ∀ ds → all not (bodies ds) ≡ true
bodies-only [] = refl
bodies-only (true ∷ ds) = bodies-only ds
bodies-only (false ∷ ds) = bodies-only ds

-- A block of signatures alone has no bodies: each one is then reported as a
-- missing definition.
_ : bodies (true ∷ true ∷ []) ≡ []
_ = refl

-- The order within each phase is the source order.
_ : bodies (true ∷ false ∷ true ∷ false ∷ []) ≡ false ∷ false ∷ []
_ = refl

-- Fixity pre-scanning, modules, and local blocks are covered by the
-- executable cases.

zero-branch : ℕ → ℕ
zero-branch zero = helper
  module ZeroBranch where
  helper : ℕ
  helper = 7
zero-branch (suc n) = ZeroBranch.helper

successor-branch : ℕ → ℕ
successor-branch zero = 0
successor-branch (suc n) = helper
  module SuccessorBranch where
  helper : ℕ
  helper = n

fixed-argument-omitted : ZeroBranch.helper ≡ 7
fixed-argument-omitted = refl

earlier-module-in-scope : zero-branch 3 ≡ 7
earlier-module-in-scope = refl

remaining-argument-exposed : SuccessorBranch.helper 5 ≡ 5
remaining-argument-exposed = refl
