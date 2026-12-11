-- feature: copatterns/functions
-- expect: accept
-- A function returning a record repeats its arguments in each copattern
-- clause.
-- note: adapted from the Agda user manual (copatterns), MIT license
module ch24_copatterns.ex03_function_arguments where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import ch24_copatterns.ex01_enumeration using (Enumeration; start; forward; backward; 3rd)

enum-Nat : Nat → Enumeration Nat
start    (enum-Nat initial) = initial
forward  (enum-Nat _) n = suc n
backward (enum-Nat _) zero    = zero
backward (enum-Nat _) (suc n) = n

test₁ : 3rd (enum-Nat 10) ≡ 13
test₁ = refl
