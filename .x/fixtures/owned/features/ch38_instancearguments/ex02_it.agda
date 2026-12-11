-- feature: instance_arguments/usage
-- expect: accept
-- `it` applies instance resolution to an arbitrary goal; the name of the
-- instance argument may be omitted.
module ch38_instancearguments.ex02_it where

open import Agda.Builtin.Nat

it : ∀ {a} {A : Set a} → {{A}} → A
it {{x}} = x

record Default (A : Set) : Set where
  field default : A

instance
  default-nat : Default Nat
  default-nat = record { default = 7 }

seven : Default Nat
seven = it
