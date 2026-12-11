{-# OPTIONS --hidden-argument-puns #-}
-- feature: syntactic_sugar/hidden_argument_puns
-- expect: accept
module ch16_syntactic_sugar.ex02_parenthesised_hidden_is_positional where

-- `{(n)}` is not a pun, so it still matches the first hidden argument by
-- position, even though that argument is called `m`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

first : {m n : Nat} → Nat
first {(n)} = n

picksByPosition : first {1} {2} ≡ 1
picksByPosition = refl
