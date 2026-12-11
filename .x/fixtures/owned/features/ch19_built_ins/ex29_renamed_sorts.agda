{-# OPTIONS --prop --two-level --level-universe #-}
-- feature: built_ins/sorts
-- expect: accept
module ch19_built_ins.ex29_renamed_sorts where

-- The sort built-ins live in `Agda.Primitive`; importing it with a
-- renaming gives the sorts other names.

open import Agda.Primitive renaming (Set to Type; Setω to Typeω; Prop to Proposition)

Id : Type → Type
Id A = A

Polymorphic : Typeω
Polymorphic = ∀ ℓ → Set ℓ → Set ℓ

data Squash (A : Type) : Proposition where
  squash : A → Squash A

Levels : LevelUniv
Levels = Level

Strict : SSet₁
Strict = SSet
