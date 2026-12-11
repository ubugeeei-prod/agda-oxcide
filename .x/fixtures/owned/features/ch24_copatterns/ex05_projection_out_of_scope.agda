-- feature: copatterns/scope
-- expect: reject
-- agda-error: Could not parse the left-hand side start enum-Nat
-- The fields must be in scope to be used as copatterns.
module ch24_copatterns.ex05_projection_out_of_scope where

open import Agda.Builtin.Nat

record Enumeration (A : Set) : Set where
  field
    start    : A
    forward  : A → A

enum-Nat : Enumeration Nat
start   enum-Nat = 0
forward enum-Nat n = suc n
