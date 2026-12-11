-- feature: implicit_arguments/unnamed hidden arguments
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex16_unnamed_implicit_argument where

-- A hidden argument may be unnamed, as in `{head ≤ bound} → …`. Here it
-- is solved by η-expansion because `zero ≤ zero` reduces to the unit type.

open import Agda.Builtin.Nat
open import Agda.Builtin.Unit

data ⊥ : Set where

_≤_ : Nat → Nat → Set
zero  ≤ _     = ⊤
suc m ≤ zero  = ⊥
suc m ≤ suc n = m ≤ n

data Sorted (bound : Nat) : Set where
  []   : Sorted bound
  cons : (head : Nat) → {head ≤ bound} → Sorted head → Sorted bound

example : Sorted zero
example = cons zero []
