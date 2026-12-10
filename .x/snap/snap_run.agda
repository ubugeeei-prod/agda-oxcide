{-# OPTIONS --safe --without-K #-}

module snap_run where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)

-- Paths stand for validated names. The driver selects an operation and
-- delegates each mutation of the filesystem to the snapshot library.

data Verb : Set where
  list review accept reject help unknown : Verb

data Command : Set where
  listing helping usage : Command
  reviewing : Maybe ℕ → Command
  accepting rejecting : ℕ → Command

parse : Verb → List ℕ → Command
parse list [] = listing
parse list (_ ∷ _) = usage
parse review [] = reviewing nothing
parse review (path ∷ []) = reviewing (just path)
parse review (_ ∷ _ ∷ _) = usage
parse accept [] = usage
parse accept (path ∷ []) = accepting path
parse accept (_ ∷ _ ∷ _) = usage
parse reject [] = usage
parse reject (path ∷ []) = rejecting path
parse reject (_ ∷ _ ∷ _) = usage
parse help [] = helping
parse help (_ ∷ _) = usage
parse unknown _ = usage

data Effect : Set where
  observe : Effect
  publish discard : ℕ → Effect

effect : Command → Effect
effect listing = observe
effect helping = observe
effect usage = observe
effect (reviewing _) = observe
effect (accepting path) = publish path
effect (rejecting path) = discard path

list-observes : effect (parse list []) ≡ observe
list-observes = refl

review-observes : ∀ path → effect (reviewing path) ≡ observe
review-observes path = refl

reject-discards : ∀ path → effect (parse reject (path ∷ [])) ≡ discard path
reject-discards path = refl

data Explicit : Verb → List ℕ → ℕ → Set where
  one-path : ∀ path → Explicit accept (path ∷ []) path

publication-needs-one-path : ∀ verb args path →
  effect (parse verb args) ≡ publish path → Explicit verb args path
publication-needs-one-path list [] path ()
publication-needs-one-path list (_ ∷ _) path ()
publication-needs-one-path review [] path ()
publication-needs-one-path review (_ ∷ []) path ()
publication-needs-one-path review (_ ∷ _ ∷ _) path ()
publication-needs-one-path accept [] path ()
publication-needs-one-path accept (path ∷ []) .path refl = one-path path
publication-needs-one-path accept (_ ∷ _ ∷ _) path ()
publication-needs-one-path reject [] path ()
publication-needs-one-path reject (_ ∷ []) path ()
publication-needs-one-path reject (_ ∷ _ ∷ _) path ()
publication-needs-one-path help [] path ()
publication-needs-one-path help (_ ∷ _) path ()
publication-needs-one-path unknown _ path ()

-- Each displayed region is a prefix cut at the caller's explicit budget.

infix 4 _≤_
data _≤_ : ℕ → ℕ → Set where
  empty : ∀ {n} → zero ≤ n
  step : ∀ {i n} → i ≤ n → suc i ≤ suc n

length : ∀ {A : Set} → List A → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

take : ∀ {A : Set} → ℕ → List A → List A
take zero xs = []
take (suc n) [] = []
take (suc n) (x ∷ xs) = x ∷ take n xs

take-bounded : ∀ {A : Set} n (xs : List A) → length (take n xs) ≤ n
take-bounded zero xs = empty
take-bounded (suc n) [] = empty
take-bounded (suc n) (x ∷ xs) = step (take-bounded n xs)

-- UTF-8 decoding supplies whole scalars and individual malformed bytes.
-- The source budget admits only complete decoded fragments.

remaining : ∀ {A : Set} → ℕ → List A → Maybe ℕ
remaining n [] = just n
remaining zero (_ ∷ _) = nothing
remaining (suc n) (_ ∷ xs) = remaining n xs

clip : ∀ {A : Set} → ℕ → List (List A) → List (List A)
clip n [] = []
clip n (scalar ∷ rest) with remaining n scalar
... | nothing = []
... | just n′ = scalar ∷ clip n′ rest

data Prefix (A : Set) : List A → List A → Set where
  stop : ∀ (xs : List A) → Prefix A [] xs
  keep : ∀ (x : A) {ys xs : List A} →
    Prefix A ys xs → Prefix A (x ∷ ys) (x ∷ xs)

clip-prefix : ∀ {A : Set} n (scalars : List (List A)) →
  Prefix (List A) (clip n scalars) scalars
clip-prefix n [] = stop []
clip-prefix n (scalar ∷ rest) with remaining n scalar
... | nothing = stop (scalar ∷ rest)
... | just n′ = keep scalar (clip-prefix n′ rest)
