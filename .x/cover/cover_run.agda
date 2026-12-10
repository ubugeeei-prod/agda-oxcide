{-# OPTIONS --safe --without-K #-}

module cover_run where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)

private
  variable
    n : ℕ

infixr 5 _∨_ _∪_ _◂_

data ⊥ : Set where

data _⊎_ (A B : Set) : Set where
  inj₁ : A → A ⊎ B
  inj₂ : B → A ⊎ B

_∨_ : Bool → Bool → Bool
true ∨ b = true
false ∨ b = b

sym : ∀ {A : Set} {a b : A} → a ≡ b → b ≡ a
sym refl = refl

trans : ∀ {A : Set} {a b c : A} → a ≡ b → b ≡ c → a ≡ c
trans refl same = same

-- Every process that ran an instrumented module appended one record of it:
-- a flag for each of the module's points.
data Point : ℕ → Set where
  first : Point (suc n)
  next : Point n → Point (suc n)

data Hits : ℕ → Set where
  none : Hits zero
  _◂_ : Bool → Hits n → Hits (suc n)

reached : Point n → Hits n → Bool
reached first (b ◂ _) = b
reached (next i) (_ ◂ h) = reached i h

_∪_ : Hits n → Hits n → Hits n
none ∪ none = none
(a ◂ h) ∪ (b ◂ k) = (a ∨ b) ◂ (h ∪ k)

-- A module that no process recorded starts, and stays, unreached.
unreached : ∀ {n} → Hits n
unreached {zero} = none
unreached {suc n} = false ◂ unreached

join : List (Hits n) → Hits n
join [] = unreached
join (record′ ∷ records) = record′ ∪ join records

unreached-anywhere : ∀ (i : Point n) → reached i unreached ≡ true → ⊥
unreached-anywhere (next i) was = unreached-anywhere i was

-- A module that no test links is reported with nothing reached.
join-nothing : ∀ (i : Point n) → reached i (join []) ≡ true → ⊥
join-nothing = unreached-anywhere

reached-∪ : ∀ (i : Point n) h k → reached i (h ∪ k) ≡ reached i h ∨ reached i k
reached-∪ first (a ◂ h) (b ◂ k) = refl
reached-∪ (next i) (a ◂ h) (b ◂ k) = reached-∪ i h k

∨-left : ∀ a b → a ≡ true → a ∨ b ≡ true
∨-left true b refl = refl

∨-right : ∀ a b → b ≡ true → a ∨ b ≡ true
∨-right true b was = refl
∨-right false b was = was

∨-true : ∀ a b → a ∨ b ≡ true → (a ≡ true) ⊎ (b ≡ true)
∨-true true b was = inj₁ refl
∨-true false b was = inj₂ was

data Some (i : Point n) : List (Hits n) → Set where
  here : ∀ {record′ records} → reached i record′ ≡ true → Some i (record′ ∷ records)
  there : ∀ {record′ records} → Some i records → Some i (record′ ∷ records)

-- What any process reached is counted as reached.
join-complete : ∀ (i : Point n) records → Some i records → reached i (join records) ≡ true
join-complete i (record′ ∷ records) (here was) =
  trans (reached-∪ i record′ (join records)) (∨-left (reached i record′) (reached i (join records)) was)
join-complete i (record′ ∷ records) (there later) =
  trans (reached-∪ i record′ (join records))
    (∨-right (reached i record′) (reached i (join records)) (join-complete i records later))

split : ∀ (i : Point n) record′ records → (reached i record′ ≡ true) ⊎ (reached i (join records) ≡ true) →
  (∀ (i : Point n) → reached i (join records) ≡ true → Some i records) → Some i (record′ ∷ records)
split i record′ records (inj₁ was) rest = here was
split i record′ records (inj₂ was) rest = there (rest i was)

-- Nothing is counted as reached unless some process reached it.
join-sound : ∀ records (i : Point n) → reached i (join records) ≡ true → Some i records
join-sound [] i was with join-nothing i was
... | ()
join-sound (record′ ∷ records) i was =
  split i record′ records
    (∨-true (reached i record′) (reached i (join records))
      (trans (sym (reached-∪ i record′ (join records))) was))
    (join-sound records)
