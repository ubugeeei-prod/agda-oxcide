-- feature: instance_arguments/qualified_instances
-- expect: accept
-- By default, instances only in scope under a qualified name are still
-- candidates.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex11_qualified_instances where

open import Agda.Builtin.Nat

record MyClass (A : Set) : Set where
  field myFun : A → A

open MyClass {{...}}

module Instances where
  instance myNatInstance : MyClass Nat
  myFun {{myNatInstance}} = suc

test1 : Nat
test1 = myFun 41
