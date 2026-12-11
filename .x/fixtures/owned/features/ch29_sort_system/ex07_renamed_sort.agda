-- feature: sort_system/scope
-- expect: accept
-- Sorts are ordinary names in `Agda.Primitive` and can be renamed.
module ch29_sort_system.ex07_renamed_sort where

open import Agda.Primitive renaming (Set to Type)
open import Agda.Builtin.Nat

nat : Type
nat = Nat

type : Type₁
type = Type
