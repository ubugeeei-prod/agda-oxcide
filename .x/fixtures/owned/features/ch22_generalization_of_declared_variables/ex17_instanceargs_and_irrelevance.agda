-- feature: generalization_of_declared_variables/instance_and_irrelevant_variables
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex17_instanceargs_and_irrelevance where

-- Annotations on a declared variable choose how it is generalized:
-- `{{EqN}}` as an instance argument, `.ignore` as an irrelevant hidden
-- argument. Variables are never generalized as explicit arguments.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Eq (A : Set) : Set where
  field eq : A → A → Bool

open Eq {{...}}

variable
  A : Set
  {{EqN}} : Eq Nat -- generalized as an instance argument
  .ignore : A      -- generalized as an irrelevant (implicit) argument

-- EqN occurs in the type, so it is bound as an instance argument: the
-- body finds it by instance search, and so does each call site.
withEq : Eq.eq EqN ≡ Eq.eq EqN → Nat → Nat → Bool
withEq _ x y = eq x y

instance
  EqNat : Eq Nat
  EqNat .Eq.eq = _==_

atNat : withEq refl 1 2 ≡ false
atNat = refl
