-- feature: implicit_arguments/giving implicit arguments
-- expect: reject
-- agda-error: Found an implicit application where an explicit application was
module ch05_implicit_arguments.ex05_reject_braces_for_explicit where

-- Braces can only supply an implicit argument; `id` takes its type
-- argument explicitly.

open import Agda.Builtin.Nat

id : (A : Set) → A → A
id A x = x

one : Nat
one = id {Nat} 1
