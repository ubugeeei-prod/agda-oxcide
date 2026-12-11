-- feature: instance_arguments/restricting
-- expect: accept
-- A private instance is only available inside its module; outside, the
-- public instance is used.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex08_hidden_candidate where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Default (A : Set) : Set where
  field default : A

open Default {{...}}

module M where
  private
    instance
      defaultNat : Default Nat
      defaultNat .default = 6

  test₁ : Nat
  test₁ = default

  _ : test₁ ≡ 6
  _ = refl

open M

instance
  defaultNat : Default Nat
  defaultNat .default = 42

test₂ : Nat
test₂ = default

_ : test₂ ≡ 42
_ = refl
