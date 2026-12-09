{-# OPTIONS --safe --without-K #-}
module typing where
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Dependent and implicit identity are executable correspondence examples for
-- the de Bruijn terms in the native suite, not a proof of checker refinement.
identity : (A : Set) → A → A
identity A value = value
identity-beta : (A : Set) (value : A) → identity A value ≡ value
identity-beta A value = refl

implicit-identity : {A : Set} → A → A
implicit-identity value = value
implicit-beta : {A : Set} (value : A) → implicit-identity value ≡ value
implicit-beta value = refl

data Empty : Set where
suc-injective : {m n : Nat} → suc m ≡ suc n → m ≡ n
suc-injective refl = refl

-- A universe level cannot be identified with its strict successor.
no-self-universe : (level : Nat) → level ≡ suc level → Empty
no-self-universe zero ()
no-self-universe (suc level) evidence = no-self-universe level (suc-injective evidence)

-- The native datatype checker accepts this dependent constructor telescope.
-- Its field universe fits Set1; putting Packed itself in Set would not.
data Packed : Set₁ where
  pack : (A : Set) → A → Packed

packed-type : Packed → Set
packed-type (pack A value) = A

packed-type-beta : (A : Set) (value : A) → packed-type (pack A value) ≡ A
packed-type-beta A value = refl

-- This is the induction-hypothesis convention used by the native eliminator.
induction : (P : Nat → Set) → P zero →
  ((n : Nat) → P n → P (suc n)) → (n : Nat) → P n
induction P base step zero = base
induction P base step (suc n) = step n (induction P base step n)

induction-zero : (P : Nat → Set) (base : P zero)
  (step : (n : Nat) → P n → P (suc n)) →
  induction P base step zero ≡ base
induction-zero P base step = refl

induction-successor : (P : Nat → Set) (base : P zero)
  (step : (n : Nat) → P n → P (suc n)) (n : Nat) →
  induction P base step (suc n) ≡ step n (induction P base step n)
induction-successor P base step n = refl

-- These executable mathematical laws do not refine native signature storage,
-- declaration transactions, positivity checking, or machine resource quotas.
