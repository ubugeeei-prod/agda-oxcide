-- feature: instance_arguments/declaring
-- expect: accept
-- Instances may be declared locally in a let expression.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex05_local_candidate where

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Monoid (A : Set) : Set where
  field
    mempty : A
    _<>_   : A → A → A

open Monoid {{...}}

mconcat : {A : Set} → {{Monoid A}} → List A → A
mconcat []       = mempty
mconcat (x ∷ xs) = x <> mconcat xs

sum : List Nat → Nat
sum xs =
  let instance
        NatMonoid : Monoid Nat
        NatMonoid = record { mempty = 0; _<>_ = _+_ }
  in mconcat xs

six : sum (1 ∷ 2 ∷ 3 ∷ []) ≡ 6
six = refl
