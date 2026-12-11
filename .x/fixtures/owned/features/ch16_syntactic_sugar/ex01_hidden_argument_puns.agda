{-# OPTIONS --hidden-argument-puns #-}
-- feature: syntactic_sugar/hidden_argument_puns
-- expect: accept
module ch16_syntactic_sugar.ex01_hidden_argument_puns where

-- With `--hidden-argument-puns`, the pattern `{n}` means `{n = n}`: it
-- matches the hidden argument named `n`, not the first hidden argument.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

second : {m n : Nat} → Nat
second {n} = n

picksByName : second {1} {2} ≡ 2
picksByName = refl
