-- feature: with_abstraction/termination
-- expect: accept
-- Abstracting the recursive call up front (or a partial application of
-- it) keeps it visible to the termination checker.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex26_termination_call_abstracted where

open import Agda.Builtin.Nat

postulate
  some-stuff : Nat
  T          : Nat → Set

data D : Set where
  [_] : Nat → D

fixed : D → Nat
fixed [ zero  ] = zero
fixed [ suc n ] with fixed [ n ] | some-stuff
... | rec | _ = rec

fixed₂ : Nat → D → Nat
fixed₂ _ [ zero  ] = zero
fixed₂ _ [ suc n ] with (λ m → fixed₂ m [ n ]) | some-stuff
... | rec | m = rec m
