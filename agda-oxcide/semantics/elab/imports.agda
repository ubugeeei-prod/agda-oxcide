{-# OPTIONS --safe --without-K #-}

module imports where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Opening a module brings its names into scope, filtered by directives:
-- `using` keeps only the listed names (only), `hiding` removes the listed
-- names (without).

infix 4 _∈ᵇ_

_∈ᵇ_ : ℕ → List ℕ → Bool
x ∈ᵇ [] = false
x ∈ᵇ (y ∷ ys) with x == y
... | true = true
... | false = x ∈ᵇ ys

not : Bool → Bool
not true = false
not false = true

filter : (ℕ → Bool) → List ℕ → List ℕ
filter p [] = []
filter p (x ∷ xs) with p x
... | true = x ∷ filter p xs
... | false = filter p xs

only : List ℕ → List ℕ → List ℕ
only names exported = filter (λ x → x ∈ᵇ names) exported

without : List ℕ → List ℕ → List ℕ
without names exported = filter (λ x → not (x ∈ᵇ names)) exported

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero r = refl
==-sound (suc m) (suc n) r rewrite ==-sound m n r = refl

-- A name that passes the filter satisfies it.
filter-sound : ∀ p x xs → (x ∈ᵇ filter p xs) ≡ true → p x ≡ true
filter-sound p x (y ∷ ys) q with p y in holds
filter-sound p x (y ∷ ys) q | true with x == y in same
filter-sound p x (y ∷ ys) q | true | true rewrite ==-sound x y same = holds
filter-sound p x (y ∷ ys) q | true | false = filter-sound p x ys q
filter-sound p x (y ∷ ys) q | false = filter-sound p x ys q

-- Only listed names are opened by `using` …
only-listed : ∀ names exported x →
  (x ∈ᵇ only names exported) ≡ true → (x ∈ᵇ names) ≡ true
only-listed names exported x q = filter-sound (λ y → y ∈ᵇ names) x exported q

not-true : ∀ b → not b ≡ true → b ≡ false
not-true false p = refl

-- … and a hidden name is never opened.
without-removes : ∀ names exported x →
  (x ∈ᵇ without names exported) ≡ true → (x ∈ᵇ names) ≡ false
without-removes names exported x q =
  not-true (x ∈ᵇ names) (filter-sound (λ y → not (y ∈ᵇ names)) x exported q)

-- Opening everything changes nothing; opening nothing opens nothing.
without-nothing : ∀ exported → without [] exported ≡ exported
without-nothing [] = refl
without-nothing (x ∷ xs) rewrite without-nothing xs = refl

only-nothing : ∀ exported → only [] exported ≡ []
only-nothing [] = refl
only-nothing (x ∷ xs) = only-nothing xs

-- Renaming, public re-export, and module names are covered by the
-- executable cases.
