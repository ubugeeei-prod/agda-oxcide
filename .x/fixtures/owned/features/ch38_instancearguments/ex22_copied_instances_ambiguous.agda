-- feature: instance_arguments/declaring
-- expect: reject
-- agda-error: [UnsolvedConstraints]
-- Two applications of a module make two copies of its instance, and
-- neither is more specific than the other.
module ch38_instancearguments.ex22_copied_instances_ambiguous where

open import Agda.Builtin.Nat

record Default (A : Set) : Set where
  field default : A
open Default {{...}}

module WithDefault (n : Nat) where
  instance
    defaultNat : Default Nat
    defaultNat = record { default = n }

module Three = WithDefault 3
open WithDefault 4

ambiguous : Nat
ambiguous = default
