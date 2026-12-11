{-# OPTIONS --safe --without-K --no-postfix-projections #-}

module pragmas where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

------------------------------------------------------------------------
-- Options only restrict

-- What a module may contain depends on its options. A stricter option never
-- admits a declaration that the laxer one rejects.
data Declaration : Set where
  definition postulated : Declaration
  declared-primitive : Bool → Declaration

admits : (safe : Bool) → Declaration → Bool
admits safe definition = true
admits false postulated = true
admits true postulated = false
admits safe (declared-primitive checked) = checked

safe-admits-less : ∀ d → admits true d ≡ true → admits false d ≡ true
safe-admits-less definition p = refl
safe-admits-less postulated ()
safe-admits-less (declared-primitive checked) p = p

-- A primitive is admitted only with a checked signature, regardless of mode.
primitive-needs-signature : ∀ safe → admits safe (declared-primitive false) ≡ false
primitive-needs-signature safe = refl

-- Definitions are always admitted; --safe only removes postulates.
definitions-admitted : ∀ safe → admits safe definition ≡ true
definitions-admitted safe = refl

-- Selecting prefix display leaves explicitly written postfix projections
-- available and gives both source forms the same meaning.
record Packed (A : Set) : Set where
  field
    item : A

open Packed

projection-spellings : ∀ {A} (p : Packed A) → p .item ≡ item p
projection-spellings p = refl

------------------------------------------------------------------------
-- The NATURAL builtin

-- Binding NATURAL makes a literal stand for the numeral of that size, and
-- the arithmetic builtins compute on literals what their clauses compute on
-- numerals.

numeral : ℕ → ℕ
numeral zero = zero
numeral (suc n) = suc (numeral n)

-- A literal is its numeral.
literal : ∀ n → numeral n ≡ n
literal zero = refl
literal (suc n) rewrite literal n = refl

_ : suc (suc (suc zero)) ≡ 3
_ = refl

-- Addition by its clauses agrees with addition on literals.
plus : ℕ → ℕ → ℕ
plus zero n = n
plus (suc m) n = suc (plus m n)

plus-builtin : ∀ m n → plus m n ≡ m + n
plus-builtin zero n = refl
plus-builtin (suc m) n rewrite plus-builtin m n = refl

_ : plus 20 22 ≡ 42
_ = refl

-- Pragmas that change what is checked, such as TERMINATING, are rejected by
-- the implementation; that is covered by the executable cases.
