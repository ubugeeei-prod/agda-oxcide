-- feature: copatterns/scope
-- expect: accept
-- Qualified field names work as copatterns without opening the record.
module ch24_copatterns.ex06_qualified_projection where

open import Agda.Builtin.Nat

record Enumeration (A : Set) : Set where
  field
    start    : A
    forward  : A → A

enum-Nat : Enumeration Nat
Enumeration.start   enum-Nat = 0
Enumeration.forward enum-Nat n = suc n
