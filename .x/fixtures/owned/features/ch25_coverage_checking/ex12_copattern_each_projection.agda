-- feature: coverage_checking/copatterns
-- expect: accept
-- A definition by copatterns needs exactly one clause per field.
module ch25_coverage_checking.ex12_copattern_each_projection where

open import Agda.Builtin.Nat
open import Agda.Builtin.String

record Person : Set where
  field
    name : String
    age  : Nat

open Person

bob : Person
name bob = "Bob"
age  bob = 25
