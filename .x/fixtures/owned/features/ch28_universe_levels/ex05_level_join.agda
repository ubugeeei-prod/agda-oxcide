-- feature: universe_levels/level_arithmetic
-- expect: accept
-- `lzero`, `lsuc` and `_⊔_` are the level operations; a product of types
-- at levels `n` and `m` lives at `n ⊔ m`.
-- note: adapted from the Agda user manual (universe-levels), MIT license
module ch28_universe_levels.ex05_level_join where

open import Agda.Primitive
open import Agda.Builtin.Nat

data _×_ {n m : Level} (A : Set n) (B : Set m) : Set (n ⊔ m) where
  _,_ : A → B → A × B

small : Set
small = Nat × Nat

mixed : Set₁
mixed = Nat × Set

top : Level
top = lsuc (lsuc lzero) ⊔ lzero
