-- feature: instance_arguments/declaring
-- expect: accept
-- Instances may take instance arguments, filled in recursively:
-- `Eq (List Nat)` is solved by `eqList {{eqNat}}`.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex06_recursive_instances where

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Equality

record Eq (A : Set) : Set where
  field _==_ : A → A → Bool

open Eq {{...}}

_&&_ : Bool → Bool → Bool
false && _ = false
true  && y = y

instance
  eqList : {A : Set} → {{Eq A}} → Eq (List A)
  _==_ {{eqList}} []       []       = true
  _==_ {{eqList}} (x ∷ xs) (y ∷ ys) = (x == y) && (xs == ys)
  _==_ {{eqList}} _        _        = false

  eqNat : Eq Nat
  _==_ {{eqNat}} = Agda.Builtin.Nat._==_

ex : ((1 ∷ 2 ∷ 3 ∷ []) == (1 ∷ 2 ∷ [])) ≡ false
ex = refl
