-- feature: instance_arguments/usage
-- expect: reject
-- agda-error: No instance of type Default Nat was found in scope.
-- Without a declared instance, resolution fails.
module ch38_instancearguments.ex03_no_candidates where

open import Agda.Builtin.Nat

it : ∀ {a} {A : Set a} → {{A}} → A
it {{x}} = x

record Default (A : Set) : Set where
  field default : A

seven : Default Nat
seven = it
