{-# OPTIONS --prop #-}
-- feature: sort_system/funsort
-- expect: accept
-- `funSort` computes the sort of a function type from its parts: into
-- Prop is Prop, between Sets is the join, and anything into `Setω` is
-- in `Setω`.
module ch29_sort_system.ex08_function_sorts where

open import Agda.Primitive
open import Agda.Builtin.Nat

data ⊥ : Prop where

not-nat : Prop
not-nat = Nat → ⊥

join : Set₁
join = Nat → Set

large : Setω
large = Nat → (ℓ : Level) → Set ℓ

from-large : Setω₁
from-large = (A : Setω) → A → A
