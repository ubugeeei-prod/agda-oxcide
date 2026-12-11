-- feature: core_language/internal syntax
-- expect: accept
module ch02_core_language.ex24_type_directed_instances where

-- Instance resolution is type-directed: the instance argument of `default`
-- is found from its type.

open import Agda.Builtin.Nat

record Default (A : Set) : Set where
  field value : A

instance
  default-nat : Default Nat
  default-nat = record { value = 42 }

default : {A : Set} → {{Default A}} → A
default {{d}} = Default.value d

answer : Nat
answer = default
