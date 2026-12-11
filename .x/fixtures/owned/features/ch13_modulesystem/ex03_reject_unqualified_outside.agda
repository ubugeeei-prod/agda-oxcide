-- feature: module_system/basics
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex03_reject_unqualified_outside where

-- Without opening `B`, its definition `f` has no short name outside `B`.

open import Agda.Builtin.Nat

module B where
  f : Nat → Nat
  f n = suc n

ff : Nat → Nat
ff x = f x
