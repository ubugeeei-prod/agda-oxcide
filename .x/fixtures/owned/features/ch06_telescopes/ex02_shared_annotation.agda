-- feature: telescopes/telescope bindings
-- expect: accept
module ch06_telescopes.ex02_shared_annotation where

-- Adjacent variables of the same type can share one annotation.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

separate : Set
separate = (x : Nat) (y : Bool) (z : Bool) → Bool

shared : Set
shared = (x : Nat) (y z : Bool) → Bool

same : separate ≡ shared
same = refl
