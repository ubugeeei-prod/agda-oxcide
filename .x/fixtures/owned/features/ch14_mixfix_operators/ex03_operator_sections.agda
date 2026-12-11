-- feature: mixfix_operators/name_parts
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex03_operator_sections where

-- A section leaves some underscores in place, producing a function of the
-- missing arguments.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

if_then_else_ : {A : Set} → Bool → A → A → A
if true  then x else y = x
if false then x else y = y

s1 : (if_then 1 else 2) true ≡ 1
s1 = refl

s2 : (if true then_else 2) 1 ≡ 1
s2 = refl

s3 : if false then 1 else_ 2 ≡ 2
s3 = refl

s4 : if true then_else_ 1 2 ≡ 1
s4 = refl

s5 : if_then 1 else_ false 2 ≡ 2
s5 = refl

s6 : (if_then_else 2) true 1 ≡ 1
s6 = refl

binarySection : (_+ 1) 4 ≡ (4 +_) 1
binarySection = refl
