-- feature: universe_levels/polymorphism
-- expect: accept
-- A level-polymorphic `List` works at every universe level.
-- note: adapted from the Agda user manual (universe-levels), MIT license
module ch28_universe_levels.ex01_polymorphic_list where

open import Agda.Primitive
open import Agda.Builtin.Nat

data List {n : Level} (A : Set n) : Set n where
  []   : List A
  _::_ : A → List A → List A

nats : Set
nats = List Nat

sets : Set₁
sets = List Set

sets₁ : Set₂
sets₁ = List Set₁
