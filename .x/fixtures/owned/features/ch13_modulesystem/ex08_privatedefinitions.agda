-- feature: module_system/private_definitions
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex08_privatedefinitions where

-- A private definition is ordinary inside its module and nameless outside,
-- yet the type checker still unfolds it during computation.

open import Agda.Builtin.Nat
open import Agda.Builtin.Unit

data ⊥ : Set where

module A where
  private
    IsZero’ : Nat → Set
    IsZero’ zero    = ⊤
    IsZero’ (suc n) = ⊥

  IsZero : Nat → Set
  IsZero n = IsZero’ n

open A

zeroIsZero : IsZero 0
zeroIsZero = tt
