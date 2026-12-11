-- feature: copatterns/mixing
-- expect: accept
-- Patterns on arguments and copatterns on fields mix freely.
-- note: adapted from the Agda user manual (copatterns), MIT license
module ch24_copatterns.ex04_mixed_patterns where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import ch24_copatterns.ex01_enumeration using (Enumeration; start; forward; backward; 3rd)

enum-Nat : Bool → Enumeration Nat
start    (enum-Nat true)  = 42
start    (enum-Nat false) = 0
forward  (enum-Nat _) n = suc n
backward (enum-Nat _) zero    = zero
backward (enum-Nat _) (suc n) = n

test : 3rd (enum-Nat true) ≡ 45
test = refl
