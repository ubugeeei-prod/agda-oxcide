-- feature: mixfix_operators/name_parts
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex02_mixfix_application where

-- `if_then_else_` has three name parts. Arguments fill the underscores from
-- left to right, either between the parts or after the full name.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

if_then_else_ : {A : Set} → Bool → A → A → A
if true  then x else y = x
if false then x else y = y

mixfix : if true then 1 else 2 ≡ 1
mixfix = refl

fullName : if_then_else_ false 1 2 ≡ 2
fullName = refl
