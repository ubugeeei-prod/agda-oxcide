{-# OPTIONS --safe --without-K #-}

module parse where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A : Set

infixr 5 _++_

_++_ : List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

concat : List (List A) → List A
concat [] = []
concat (xs ∷ xss) = xs ++ concat xss

-- The lines of a block, each marked true when it starts an item (it sits on
-- the block column) and false when it continues the item before it.
Lines : Set
Lines = List Bool

-- Put a line in front of the items that follow it: it joins the next item
-- when that item's first line is a continuation.
join : Bool → List Lines → List Lines
join l [] = (l ∷ []) ∷ []
join l ([] ∷ items) = (l ∷ []) ∷ items
join l ((false ∷ item) ∷ items) = (l ∷ false ∷ item) ∷ items
join l ((true ∷ item) ∷ items) = (l ∷ []) ∷ (true ∷ item) ∷ items

items : Lines → List Lines
items [] = []
items (l ∷ ls) = join l (items ls)

-- Joining a line keeps every line.
concat-join : ∀ l is → concat (join l is) ≡ l ∷ concat is
concat-join l [] = refl
concat-join l ([] ∷ is) = refl
concat-join l ((false ∷ i) ∷ is) = refl
concat-join l ((true ∷ i) ∷ is) = refl

-- Splitting a block into items loses no line and reorders none.
items-lossless : ∀ ls → concat (items ls) ≡ ls
items-lossless [] = refl
items-lossless (l ∷ ls) rewrite concat-join l (items ls) | items-lossless ls = refl

-- Consecutive rewrite keywords rewrite in order, like one list.
items-lossless′ : ∀ ls → concat (items ls) ≡ ls
items-lossless′ [] = refl
items-lossless′ (l ∷ ls)
  rewrite concat-join l (items ls)
  rewrite items-lossless′ ls
  = refl

-- Two declarations on the block column are two items; a deeper line belongs
-- to the declaration before it.
_ : items (true ∷ false ∷ true ∷ []) ≡ (true ∷ false ∷ []) ∷ (true ∷ []) ∷ []
_ = refl

_ : items (true ∷ true ∷ []) ≡ (true ∷ []) ∷ (true ∷ []) ∷ []
_ = refl

-- The native parser decides items from token columns while it parses; this
-- model takes the classification of each line as given.

module Constant (b : Bool) where
  value : Bool
  value = b

-- A let opening in a module telescope opens the module for the rest of the
-- telescope and for the body, like (open Constant b).
module Opening (b : Bool) (let open Constant b) (same : value ≡ b) where
  again : value ≡ b
  again = same
