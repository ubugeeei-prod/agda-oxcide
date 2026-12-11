{-# OPTIONS --sized-types #-}
-- feature: sized-types/coinduction
-- expect: accept
-- note: adapted from the Agda user manual (sized-types), MIT license
module ch43_sized_types.ex11_sized_languages where

-- A decidable language is an infinite trie: `ν` says whether the empty
-- word is in it, and `δ` takes the derivative by a character. The size
-- index lets union and concatenation sit around corecursive calls.

open import Agda.Builtin.Size
open import Agda.Builtin.Bool

_∨_ : Bool → Bool → Bool
true  ∨ _ = true
false ∨ b = b

_∧_ : Bool → Bool → Bool
true  ∧ b = b
false ∧ _ = false

if_then_else_ : {A : Set} → Bool → A → A → A
if true  then x else _ = x
if false then _ else y = y

record Lang (i : Size) (A : Set) : Set where
  coinductive
  field
    ν : Bool
    δ : {j : Size< i} → A → Lang j A

open Lang public

∅ : {i : Size} {A : Set} → Lang i A
ν ∅   = false
δ ∅ _ = ∅

ε : {i : Size} {A : Set} → Lang i A
ν ε   = true
δ ε _ = ∅

infix  0 if_then_else_
infixl 10 _+_
infixl 20 _·_
infixl 30 _*

_+_ : {i : Size} {A : Set} → Lang i A → Lang i A → Lang i A
ν (a + b)   = ν a ∨ ν b
δ (a + b) x = δ a x + δ b x

_·_ : {i : Size} {A : Set} → Lang i A → Lang i A → Lang i A
ν (a · b)   = ν a ∧ ν b
δ (a · b) x = if ν a then δ a x · b + δ b x else δ a x · b

_* : {i : Size} {A : Set} → Lang i A → Lang i A
ν (a *)   = true
δ (a *) x = δ a x · a *
