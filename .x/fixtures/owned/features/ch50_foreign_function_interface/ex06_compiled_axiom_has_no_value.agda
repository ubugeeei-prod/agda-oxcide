-- feature: foreign-function-interface/compile-code
-- expect: reject
-- agda-error: answer != 42 of type Nat
module ch50_foreign_function_interface.ex06_compiled_axiom_has_no_value where

-- A COMPILE pragma gives a postulate no definition for the type checker,
-- so its Haskell value cannot be used in a proof.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

postulate
  answer : Nat

{-# COMPILE GHC answer = 42 #-}

isFortyTwo : answer ≡ 42
isFortyTwo = refl
