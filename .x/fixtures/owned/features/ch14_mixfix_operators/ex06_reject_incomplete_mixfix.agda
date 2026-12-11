-- feature: mixfix_operators/name_parts
-- expect: reject
-- agda-error: Could not parse the application if true then 1
module ch14_mixfix_operators.ex06_reject_incomplete_mixfix where

-- Every name part must appear: `if … then …` without `else` matches no
-- operator in scope.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

if_then_else_ : {A : Set} → Bool → A → A → A
if true  then x else y = x
if false then x else y = y

missingElse : Nat
missingElse = if true then 1
