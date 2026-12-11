-- feature: copatterns/records
-- expect: accept
-- With copatterns, each field is defined by its own clauses, which may
-- pattern match further; the result computes like the record expression.
module ch24_copatterns.ex02_copattern_definition where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import ch24_copatterns.ex01_enumeration using (Enumeration; start; forward; backward; 3rd; backward-2)

enum-Nat : Enumeration Nat
start    enum-Nat = 0
forward  enum-Nat n = suc n
backward enum-Nat zero    = zero
backward enum-Nat (suc n) = n

test₁ : 3rd enum-Nat ≡ 3
test₁ = refl

test₂ : backward-2 enum-Nat 5 ≡ 3
test₂ = refl
