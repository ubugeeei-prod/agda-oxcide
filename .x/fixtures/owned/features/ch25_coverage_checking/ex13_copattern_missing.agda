-- feature: coverage_checking/copatterns
-- expect: reject
-- agda-error: [CoverageIssue]
-- Omitting the clause for the field `age` leaves the record incomplete.
module ch25_coverage_checking.ex13_copattern_missing where

open import Agda.Builtin.Nat
open import Agda.Builtin.String

record Person : Set where
  field
    name : String
    age  : Nat

open Person

bob : Person
name bob = "Bob"
