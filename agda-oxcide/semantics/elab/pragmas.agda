{-# OPTIONS --safe --without-K --no-postfix-projections #-}

module pragmas where

open import Agda.Builtin.Nat using (zero; suc; _+_; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)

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

------------------------------------------------------------------------
-- Each builtin is bound once

-- The builtins of a module, including those its imports bring, name
-- definitions. Builtins and definitions are numbered here.
data Binding : Set where
  _↦_ : (builtin target : ℕ) → Binding

data Answer : Set where
  unbound : Answer
  bound : ℕ → Answer

choose : Bool → Answer → Answer → Answer
choose true here later = here
choose false here later = later

lookup : ℕ → List Binding → Answer
lookup builtin [] = unbound
lookup builtin ((other ↦ target) ∷ rest) =
  choose (builtin == other) (bound target) (lookup builtin rest)

-- Binding a builtin that is already bound is refused, as Agda refuses a
-- duplicate binding.
data Outcome : Set where
  refused : Outcome
  extended : List Binding → Outcome

extend : Answer → ℕ → ℕ → List Binding → Outcome
extend unbound builtin target scope =
  extended ((builtin ↦ target) ∷ scope)
extend (bound _) builtin target scope = refused

bind : ℕ → ℕ → List Binding → Outcome
bind builtin target scope =
  extend (lookup builtin scope) builtin target scope

refuses-rebinding : ∀ builtin target scope earlier →
  lookup builtin scope ≡ bound earlier →
  bind builtin target scope ≡ refused
refuses-rebinding builtin target scope earlier p
  rewrite p = refl

-- So a successful binding never changes what an earlier one answers: what
-- was checked against one binding is never used under another.
data Empty : Set where

different : ∀ {answer : Answer} {target} →
  answer ≡ unbound → answer ≡ bound target → Empty
different refl ()

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero p = refl
==-sound zero (suc n) ()
==-sound (suc m) zero ()
==-sound (suc m) (suc n) p rewrite ==-sound m n p = refl

unbound-at : ∀ {m n} scope → m ≡ n →
  lookup n scope ≡ unbound → lookup m scope ≡ unbound
unbound-at scope refl p = p

keeps : ∀ same {here later target} →
  (same ≡ true → later ≡ unbound) → later ≡ bound target →
  choose same here later ≡ bound target
keeps false fresh old = old
keeps true fresh old with different (fresh refl) old
... | ()

binding-keeps-answers : ∀ builtin target scope other earlier →
  lookup builtin scope ≡ unbound →
  lookup other scope ≡ bound earlier →
  lookup other ((builtin ↦ target) ∷ scope) ≡ bound earlier
binding-keeps-answers builtin target scope other earlier fresh old =
  keeps (other == builtin)
    (λ same → unbound-at scope (==-sound other builtin same) fresh) old

-- Pragmas that change what is checked, such as TERMINATING, are rejected by
-- the implementation; that is covered by the executable cases.
