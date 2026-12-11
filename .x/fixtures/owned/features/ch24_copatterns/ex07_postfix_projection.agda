-- feature: copatterns/postfix
-- expect: accept
-- Copatterns may use postfix projection syntax `.field`, which needs no
-- open, and pattern-matching lambdas may use it too.
module ch24_copatterns.ex07_postfix_projection where

open import Agda.Builtin.Nat

record Enumeration (A : Set) : Set where
  field
    start    : A
    forward  : A → A

enum-Nat : Enumeration Nat
enum-Nat .Enumeration.start     = 0
enum-Nat .Enumeration.forward n = suc n

enum-from : Nat → Enumeration Nat
enum-from n = λ where
  .Enumeration.start     → n
  .Enumeration.forward m → suc m
