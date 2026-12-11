{-# OPTIONS --safe --without-K #-}

module split_order_fields where

-- After [raised], the clauses split the record argument first: the field
-- of [q] stands where [x] was written, left of the Bool inside [checked].
-- Closed arguments still reduce through every clause.

open import Agda.Builtin.Equality using (_≡_; refl)

data Bool : Set where
  true false : Bool

data Maybe : Set where
  nothing : Maybe
  just : Bool → Maybe

data Check : Set where
  raised : Check
  checked : Bool → Check

record Q : Set where
  constructor q
  field
    stored : Maybe

h : Q → Check → Bool
h x raised = true
h (q (just b)) (checked true) = b
h (q nothing) (checked true) = true
h x (checked false) = false

raised-any : ∀ x → h x raised ≡ true
raised-any x = refl

just-true : ∀ b → h (q (just b)) (checked true) ≡ b
just-true b = refl

nothing-false : h (q nothing) (checked false) ≡ false
nothing-false = refl

just-false : ∀ b → h (q (just b)) (checked false) ≡ false
just-false b = refl
