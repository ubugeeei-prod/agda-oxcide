{-# OPTIONS --no-qualified-instances #-}
-- feature: instance_arguments/qualified_instances
-- expect: reject
-- agda-error: No instance of type MyClass Nat was found in scope.
-- With --no-qualified-instances, the module must be opened first.
module ch38_instancearguments.ex12_no_qualified_instances where

open import Agda.Builtin.Nat

record MyClass (A : Set) : Set where
  field myFun : A → A

open MyClass {{...}}

module Instances where
  instance myNatInstance : MyClass Nat
  myFun {{myNatInstance}} = suc

test1 : Nat
test1 = myFun 41
