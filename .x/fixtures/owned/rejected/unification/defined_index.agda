-- Pinned Agda 2.8.0 rejects this module with [SplitError.UnificationStuck].

module defined_index where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

double : Nat → Nat
double zero    = zero
double (suc n) = suc (suc (double n))

half : (n : Nat) → double n ≡ zero → n ≡ zero
half n refl = refl
