{-# OPTIONS --safe --without-K #-}

module datatypes where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A constructor fits in its datatype's universe when every field does. The
-- checker compares one level, the maximum over the fields, with the
-- datatype's level; these are the same test.

infix 4 _≤ᵇ_

_≤ᵇ_ : ℕ → ℕ → Bool
zero ≤ᵇ n = true
suc m ≤ᵇ zero = false
suc m ≤ᵇ suc n = m ≤ᵇ n

infixl 6 _⊔_

_⊔_ : ℕ → ℕ → ℕ
zero ⊔ n = n
suc m ⊔ zero = suc m
suc m ⊔ suc n = suc (m ⊔ n)

infixr 6 _∧_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

-- Every field fits.
all-fit : List ℕ → ℕ → Bool
all-fit [] d = true
all-fit (ℓ ∷ ℓs) d = (ℓ ≤ᵇ d) ∧ all-fit ℓs d

-- The level of the whole constructor telescope.
maximum : List ℕ → ℕ
maximum [] = 0
maximum (ℓ ∷ ℓs) = ℓ ⊔ maximum ℓs

∧-true : ∀ b → b ∧ true ≡ b
∧-true true = refl
∧-true false = refl

-- A maximum fits exactly when both of its parts do.
⊔-fits : ∀ m n d → (m ⊔ n ≤ᵇ d) ≡ (m ≤ᵇ d) ∧ (n ≤ᵇ d)
⊔-fits zero n d = refl
⊔-fits (suc m) zero zero = refl
⊔-fits (suc m) zero (suc d) rewrite ∧-true (m ≤ᵇ d) = refl
⊔-fits (suc m) (suc n) zero = refl
⊔-fits (suc m) (suc n) (suc d) = ⊔-fits m n d

-- Comparing the maximum is comparing every field.
maximum-fits : ∀ ℓs d → (maximum ℓs ≤ᵇ d) ≡ all-fit ℓs d
maximum-fits [] d = refl
maximum-fits (ℓ ∷ ℓs) d rewrite ⊔-fits ℓ (maximum ℓs) d | maximum-fits ℓs d = refl

-- A constructor with a field in Set₁ does not fit in Set, and does in Set₁.
_ : all-fit (1 ∷ 0 ∷ []) 0 ≡ false
_ = refl

_ : all-fit (1 ∷ 0 ∷ []) 1 ≡ true
_ = refl

-- A constructor without fields fits anywhere.
_ : ∀ d → all-fit [] d ≡ true
_ = λ d → refl

-- Levels with variables are compared by the kernel's level normal form; the
-- parameter and index telescopes are covered by the executable cases.

data Vec (A : Set) : ℕ → Set where
  nil : Vec A 0
  cons : ∀ {n} → A → Vec A n → Vec A (suc n)

private
  variable
    k : ℕ

-- The element type is a parameter, and the length is a hidden index.
data Witness (A : Set) : Vec A k → Set where
  empty : Witness A nil
  step : ∀ {x} {xs : Vec A k} → Witness A xs → Witness A (cons x xs)

witness : Witness ℕ {k = 1} (cons 0 nil)
witness = step empty

witness-length : ∀ {A : Set} {xs : Vec A k} → Witness A xs → ℕ
witness-length empty = 0
witness-length (step rest) = suc (witness-length rest)

length-one : witness-length witness ≡ 1
length-one = refl

-- The same generalized index can constrain a constructor field and result.
private
  variable
    n : ℕ

data Bounded : ℕ → Set where
  first : Bounded (suc n)
  next : Bounded n → Bounded (suc n)

value : Bounded n → ℕ
value first = zero
value (next i) = suc (value i)

count-steps : value (next (next (first {n = zero}))) ≡ 2
count-steps = refl

-- The constructor's enclosing parameters determine the type of its
-- untyped field through the dependent index of the returned datatype.
module _ {A : Set} (equal : A → A → Set) where
  data Related (x y : A) : Set where
    proof : equal x y → Related x y

  data IsEquality {x y} : Related x y → Set where
    exact : ∀ evidence → IsEquality (proof evidence)

  recover : {x y : A} {r : Related x y} → IsEquality r → equal x y
  recover (exact evidence) = evidence
