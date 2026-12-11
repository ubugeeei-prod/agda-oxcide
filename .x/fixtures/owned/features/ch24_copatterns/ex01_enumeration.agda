-- feature: copatterns/records
-- expect: accept
-- The record used by the following cases, defined here without
-- copatterns, by a record expression.
-- note: adapted from the Agda user manual (copatterns), MIT license
module ch24_copatterns.ex01_enumeration where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Enumeration (A : Set) : Set where
  constructor enumeration
  field
    start    : A
    forward  : A → A
    backward : A → A

open Enumeration public

3rd : {A : Set} → Enumeration A → A
3rd e = forward e (forward e (forward e (start e)))

backward-2 : {A : Set} → Enumeration A → A → A
backward-2 e a = backward e (backward e a)

pred : Nat → Nat
pred zero    = zero
pred (suc x) = x

enum-Nat : Enumeration Nat
enum-Nat = record { start = 0 ; forward = suc ; backward = pred }

test₁ : 3rd enum-Nat ≡ 3
test₁ = refl

test₂ : backward-2 enum-Nat 5 ≡ 3
test₂ = refl
