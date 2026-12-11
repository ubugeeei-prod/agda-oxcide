-- feature: sized-types/size-indices
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch43_sized_types.ex03_unsized_division where

-- The same division without sizes fails: the termination checker cannot
-- see through `monus` that its result is smaller than `suc m`.

open import Agda.Builtin.Nat

monus : Nat → Nat → Nat
monus zero    _       = zero
monus (suc m) zero    = suc m
monus (suc m) (suc n) = monus m n

div : Nat → Nat → Nat
div zero    _ = zero
div (suc m) n = suc (div (monus m n) n)
