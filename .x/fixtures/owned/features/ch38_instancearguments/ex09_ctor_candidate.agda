-- feature: instance_arguments/constructor_instances
-- expect: accept
-- A constructor with only implicit arguments may be an instance; here
-- `refl` discharges arithmetic side conditions.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex09_ctor_candidate where

open import Agda.Builtin.Nat

data _≡_ {a} {A : Set a} (x : A) : A → Set a where
  instance refl : x ≡ x

infix 4 _≡_

data Fin : Nat → Set where
  zero : ∀ {n} → Fin (suc n)
  suc  : ∀ {n} → Fin n → Fin (suc n)

mkFin : ∀ {n} (m : Nat) → {{suc m - n ≡ 0}} → Fin n
mkFin {zero}  m {{}}
mkFin {suc n} zero    = zero
mkFin {suc n} (suc m) = suc (mkFin m)

five : Fin 6
five = mkFin 5
