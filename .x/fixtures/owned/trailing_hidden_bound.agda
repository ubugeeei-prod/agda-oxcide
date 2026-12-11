{-# OPTIONS --safe --without-K #-}

module trailing_hidden_bound where

-- A clause binds the hidden arguments after its last pattern, but a let
-- binding abbreviates a lambda and binds none of them. Pinned Agda 2.8.0
-- accepts this module.

open import Agda.Builtin.Nat using (Nat; zero; suc)

pick : {y : Nat} → Nat
pick {y} = y

after : Nat → {y : Nat} → Nat
after zero {y} = y
after (suc n) = n

within : Nat → Nat
within n =
  let first : {y : Nat} → Nat
      first = λ {y} → y
      second : Nat → {y : Nat} → Nat
      second x = λ {y} → x
  in first {second n {n}}
