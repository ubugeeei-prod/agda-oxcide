{-# OPTIONS --safe --without-K #-}

module inline_vec where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)

-- Model both the inline vector and the immutable array using their sequences
-- of captured elements. The wide representation begins at three elements.

data Vector (A : Set) : Set where
  empty : Vector A
  one : A → Vector A
  two : A → A → Vector A
  wide : A → A → A → List A → Vector A

pack : ∀ {A : Set} → List A → Vector A
pack [] = empty
pack (x ∷ []) = one x
pack (x ∷ y ∷ []) = two x y
pack (x ∷ y ∷ z ∷ xs) = wide x y z xs

elements : ∀ {A : Set} → Vector A → List A
elements empty = []
elements (one x) = x ∷ []
elements (two x y) = x ∷ y ∷ []
elements (wide x y z xs) = x ∷ y ∷ z ∷ xs

pack-order : ∀ {A : Set} (xs : List A) → elements (pack xs) ≡ xs
pack-order [] = refl
pack-order (x ∷ []) = refl
pack-order (x ∷ y ∷ []) = refl
pack-order (x ∷ y ∷ z ∷ xs) = refl

length : ∀ {A : Set} → List A → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

size : ∀ {A : Set} → Vector A → ℕ
size empty = zero
size (one x) = 1
size (two x y) = 2
size (wide x y z xs) = suc (suc (suc (length xs)))

size-pack : ∀ {A : Set} (xs : List A) → size (pack xs) ≡ length xs
size-pack [] = refl
size-pack (x ∷ []) = refl
size-pack (x ∷ y ∷ []) = refl
size-pack (x ∷ y ∷ z ∷ xs) = refl

at : ∀ {A : Set} → List A → ℕ → Maybe A
at [] index = nothing
at (x ∷ xs) zero = just x
at (x ∷ xs) (suc i) = at xs i

get : ∀ {A : Set} → Vector A → ℕ → Maybe A
get empty index = nothing
get (one x) zero = just x
get (one x) (suc i) = nothing
get (two x y) zero = just x
get (two x y) (suc zero) = just y
get (two x y) (suc (suc i)) = nothing
get (wide x y z xs) index = at (x ∷ y ∷ z ∷ xs) index

get-pack : ∀ {A : Set} (xs : List A) index → get (pack xs) index ≡ at xs index
get-pack [] index = refl
get-pack (x ∷ []) zero = refl
get-pack (x ∷ []) (suc i) = refl
get-pack (x ∷ y ∷ []) zero = refl
get-pack (x ∷ y ∷ []) (suc zero) = refl
get-pack (x ∷ y ∷ []) (suc (suc i)) = refl
get-pack (x ∷ y ∷ z ∷ xs) index = refl

past-end-is-absent : ∀ {A : Set} (xs : List A) extra →
  at xs (length xs + extra) ≡ nothing
past-end-is-absent [] extra = refl
past-end-is-absent (x ∷ xs) extra = past-end-is-absent xs extra

packed-past-end-is-absent : ∀ {A : Set} (xs : List A) extra →
  get (pack xs) (size (pack xs) + extra) ≡ nothing
packed-past-end-is-absent xs extra
  rewrite size-pack xs | get-pack xs (length xs + extra) =
  past-end-is-absent xs extra

data Index : Set where
  negative nonnegative : ℕ → Index

lookup : ∀ {A : Set} → Vector A → Index → Maybe A
lookup vector (negative i) = nothing
lookup vector (nonnegative i) = get vector i

negative-is-absent : ∀ {A : Set} (vector : Vector A) i →
  lookup vector (negative i) ≡ nothing
negative-is-absent vector i = refl
