{-# OPTIONS --safe --without-K #-}

module mutants where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Nat using (Nat; _==_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A wrapper reads one switch: whether the running mutant is its own. With the
-- switch off it computes what the source wrote; with it on, the mutation.

if_then_else_ : {A : Set} → Bool → A → A → A
if true then a else b = a
if false then a else b = b

not : Bool → Bool
not true = false
not false = true

_xor_ : Bool → Bool → Bool
a xor false = a
a xor true = not a

_∧_ _∨_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false
true ∨ b = true
false ∨ b = b

-- (Stdlib.( <> ) e on)
flip : Bool → Bool → Bool
flip on e = e xor on

flip-off : ∀ e → flip false e ≡ e
flip-off e = refl

flip-on : ∀ e → flip true e ≡ not e
flip-on e = refl

-- (if on then other else e)
literal : {A : Set} → Bool → A → A → A
literal on other e = if on then other else e

literal-off : {A : Set} (other e : A) → literal false other e ≡ e
literal-off other e = refl

-- (if l then r || on else false)
drop-and : Bool → Bool → Bool → Bool
drop-and on l r = if l then (r ∨ on) else false

drop-and-off : ∀ l r → drop-and false l r ≡ (l ∧ r)
drop-and-off true true = refl
drop-and-off true false = refl
drop-and-off false r = refl

drop-and-on : ∀ l r → drop-and true l r ≡ l
drop-and-on true true = refl
drop-and-on true false = refl
drop-and-on false r = refl

-- (if l then true else r && not on)
drop-or : Bool → Bool → Bool → Bool
drop-or on l r = if l then true else (r ∧ not on)

drop-or-off : ∀ l r → drop-or false l r ≡ (l ∨ r)
drop-or-off true r = refl
drop-or-off false true = refl
drop-or-off false false = refl

drop-or-on : ∀ l r → drop-or true l r ≡ l
drop-or-on true r = refl
drop-or-on false true = refl
drop-or-on false false = refl

-- The switch of site k is on exactly when the running mutant is k.
switch : Nat → Nat → Bool
switch running k = running == k
