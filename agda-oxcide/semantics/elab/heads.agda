{-# OPTIONS --safe --without-K #-}

module heads where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A name refers to the innermost local variable of that spelling, and to a
-- definition in scope only when no local variable has it.

data Head : Set where
  local : ℕ → Head
  global : ℕ → Head
  unbound : Head

position : ℕ → List ℕ → Maybe ℕ
position x [] = nothing
position x (y ∷ ys) with x == y | position x ys
... | true | _ = just 0
... | false | just i = just (suc i)
... | false | nothing = nothing

resolve : ℕ → (locals globals : List ℕ) → Head
resolve x locals globals with position x locals | position x globals
... | just i | _ = local i
... | nothing | just g = global g
... | nothing | nothing = unbound

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- The innermost binding wins: a variable bound last is at index 0.
innermost : ∀ x locals → position x (x ∷ locals) ≡ just 0
innermost x locals rewrite ==-refl x = refl

-- A local variable shadows every definition of the same name.
local-shadows : ∀ x locals globals → resolve x (x ∷ locals) globals ≡ local 0
local-shadows x locals globals rewrite innermost x locals = refl

-- Without a local variable the definition in scope is used.
falls-through : ∀ x globals g →
  position x globals ≡ just g → resolve x [] globals ≡ global g
falls-through x globals g p rewrite p = refl

-- A name bound nowhere is an error, never a guess.
nowhere : ∀ x → resolve x [] [] ≡ unbound
nowhere x = refl

-- Binding another name leaves the index of an outer variable one deeper.
weaken : ∀ x y locals i → (x == y) ≡ false →
  position x locals ≡ just i → position x (y ∷ locals) ≡ just (suc i)
weaken x y locals i x≢y p rewrite x≢y | p = refl

-- Constructor overloading, sort names with level subscripts, and the
-- relevance check on variables are covered by the executable cases.
