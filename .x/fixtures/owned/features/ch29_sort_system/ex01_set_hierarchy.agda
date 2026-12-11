-- feature: sort_system/universes
-- expect: accept
-- `Set : Set₁ : Set₂ : …`; `Set` abbreviates `Set₀`, and `Set0`, `Set1`
-- are ASCII spellings of the subscripted sorts.
module ch29_sort_system.ex01_set_hierarchy where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

bool : Set
bool = Bool

set : Set₁
set = Set₀

set₁ : Set2
set₁ = Set1

nat : Set0
nat = Nat
