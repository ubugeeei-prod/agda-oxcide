-- feature: built_ins/strictness
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex42_strictness where

-- `primForce x f` reduces to `f x` once `x` is in weak head normal form;
-- `primForceLemma` proves the two equal.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Strict

infixr 0 _$!_
_$!_ : ∀ {a b} {A : Set a} {B : A → Set b} → (∀ x → B x) → ∀ x → B x
f $! x = primForce x f

-- pow n a = a 2ⁿ, without a chain of `a + a` thunks
pow : Nat → Nat → Nat
pow zero    a = a
pow (suc n) a = pow n $! a + a

computed : pow 10 1 ≡ 1024
computed = refl

lemma : primForce 3 suc ≡ suc 3
lemma = primForceLemma 3 suc
