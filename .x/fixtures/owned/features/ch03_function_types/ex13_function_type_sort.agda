-- feature: function_types/sorts
-- expect: accept
module ch03_function_types.ex13_function_type_sort where

-- A function type lives in the larger sort of its domain and codomain:
-- quantifying over `Set` yields a type in `Set₁`.

open import Agda.Builtin.Nat

small : Set
small = Nat → Nat

large : Set₁
large = (A : Set) → A → A
