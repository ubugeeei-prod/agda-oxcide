{-# OPTIONS --safe --without-K #-}

module patterns where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Char using (Char)
open import Agda.Builtin.String using (String; primStringUncons)
open import Agda.Builtin.Sigma using (_,_)

module LiteralPatterns where
  classify : String → ℕ
  classify "" = 1
  classify "猫" = 2
  classify "犬" = 3
  classify "pine" = 4
  classify _ = 0

  character : Char → ℕ
  character 'a' = 1
  character '😀' = 2
  character _ = 0

  suffix : String → ℕ
  suffix input with primStringUncons input
  ... | nothing = 0
  ... | just (_ , rest) = classify rest

  empty : classify "" ≡ 1
  empty = refl

  different : classify "pine" ≡ 4
  different = refl

  fallback : classify "bird" ≡ 0
  fallback = refl

  scalar : character '😀' ≡ 2
  scalar = refl

  slice : suffix "😀犬" ≡ 3
  slice = refl

module Qualified where
  data Triple : Set where
    _◁_▷_ : ℕ → ℕ → ℕ → Triple

first-qualified : Qualified.Triple → ℕ
first-qualified (x Qualified.◁ y ▷ z) = x

first-qualified-β : first-qualified (zero Qualified.◁ suc zero ▷ zero) ≡ zero
first-qualified-β = refl

-- The patterns written for a constructor are aligned with its fields. A
-- hidden field that has no pattern gets a wildcard; an explicit field must
-- have one.

data Visibility : Set where
  explicit hidden : Visibility

data Pattern : Set where
  wildcard : Pattern
  written : ℕ → Pattern

record Given : Set where
  constructor _∶_
  field
    visibility : Visibility
    shape : Pattern

size : ∀ {A : Set} → List A → ℕ
size [] = 0
size (_ ∷ xs) = suc (size xs)

cons : Pattern → Maybe (List Pattern) → Maybe (List Pattern)
cons p nothing = nothing
cons p (just ps) = just (p ∷ ps)

align : List Visibility → List Given → Maybe (List Pattern)
align [] [] = just []
align [] (_ ∷ _) = nothing
align (explicit ∷ fs) [] = nothing
align (explicit ∷ fs) ((explicit ∶ p) ∷ gs) = cons p (align fs gs)
align (explicit ∷ fs) ((hidden ∶ p) ∷ gs) = nothing
align (hidden ∷ fs) [] = cons wildcard (align fs [])
align (hidden ∷ fs) ((hidden ∶ p) ∷ gs) = cons p (align fs gs)
align (hidden ∷ fs) ((explicit ∶ p) ∷ gs) =
  cons wildcard (align fs ((explicit ∶ p) ∷ gs))

-- A successful alignment yields exactly one pattern per field.
align-size : ∀ fs gs ps → align fs gs ≡ just ps → size ps ≡ size fs
align-size [] [] .[] refl = refl
align-size (explicit ∷ fs) ((explicit ∶ p) ∷ gs) ps eq with align fs gs in rest
align-size (explicit ∷ fs) ((explicit ∶ p) ∷ gs) .(p ∷ qs) refl | just qs
  rewrite align-size fs gs qs rest = refl
align-size (hidden ∷ fs) [] ps eq with align fs [] in rest
align-size (hidden ∷ fs) [] .(wildcard ∷ qs) refl | just qs
  rewrite align-size fs [] qs rest = refl
align-size (hidden ∷ fs) ((hidden ∶ p) ∷ gs) ps eq with align fs gs in rest
align-size (hidden ∷ fs) ((hidden ∶ p) ∷ gs) .(p ∷ qs) refl | just qs
  rewrite align-size fs gs qs rest = refl
align-size (hidden ∷ fs) ((explicit ∶ p) ∷ gs) ps eq
  with align fs ((explicit ∶ p) ∷ gs) in rest
align-size (hidden ∷ fs) ((explicit ∶ p) ∷ gs) .(wildcard ∷ qs) refl | just qs
  rewrite align-size fs ((explicit ∶ p) ∷ gs) qs rest = refl

-- A constructor with only hidden fields needs no pattern at all.
_ : align (hidden ∷ hidden ∷ []) [] ≡ just (wildcard ∷ wildcard ∷ [])
_ = refl

-- Too many patterns, and a missing explicit one, are errors.
_ : align [] ((explicit ∶ wildcard) ∷ []) ≡ nothing
_ = refl

_ : align (explicit ∷ []) [] ≡ nothing
_ = refl

-- Named hidden patterns, which may skip earlier hidden fields, and the
-- grouping of with-clauses are covered by the executable cases.

-- A record pattern names the fields it matches. The written names select
-- the record, the fields are matched in declaration order, and every field
-- that is not written is a wildcard, including a hidden one.
module RecordPatterns where
  open import Agda.Builtin.Nat using (_+_)

  record Pair : Set where
    constructor pair
    field
      fst : ℕ
      snd : ℕ

  record Sized : Set where
    field
      {count} : ℕ
      value : ℕ

  swap : Pair → Pair
  swap record { snd = b ; fst = a } = record { fst = b ; snd = a }

  first : Pair → ℕ
  first record { fst = a } = a

  total : Sized → ℕ
  total record { value = v ; count = n } = n + v

  value-only : Sized → ℕ
  value-only record { value = v } = v

  nested : Pair → Pair → ℕ
  nested record { fst = suc a } record { snd = b } = a + b
  nested record { fst = zero } _ = 0

  _ : swap (pair 1 2) ≡ pair 2 1
  _ = refl

  _ : first (pair 3 4) ≡ 3
  _ = refl

  _ : total (record { count = 3 ; value = 4 }) ≡ 7
  _ = refl

  _ : value-only (record { count = 3 ; value = 4 }) ≡ 4
  _ = refl

  _ : nested (pair 5 0) (pair 0 6) ≡ 10
  _ = refl

-- Only constructors and pattern synonyms are operators in a pattern. A part
-- of any other operator in scope, such as [↭] of the type former [_↭_],
-- names a variable there, in a with binding and in a let binding alike.
module OperatorPartVariables where
  open import Agda.Builtin.Nat using (_+_)
  open import Agda.Builtin.Sigma using (Σ)

  data _↭_ : ℕ → ℕ → Set where
    same : ∀ {n} → n ↭ n

  pair : ℕ → Σ ℕ (λ _ → ℕ)
  pair n = n , suc n

  with-bound : ℕ → ℕ
  with-bound n with a , ↭ ← pair n = a + ↭

  let-bound : ℕ → ℕ
  let-bound n = let a , ↭ = pair n in a + ↭

  _ : with-bound 2 ≡ 5
  _ = refl

  _ : let-bound 2 ≡ 5
  _ = refl
