-- feature: instance_arguments/constructor_instances
-- expect: reject
-- agda-error: No instance of type 6 - 5 ≡ 0 was found in scope.
-- `mkFin 5 : Fin 5` needs `6 - 5 ≡ 0`, which no instance provides.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex10_ctor_candidate_fails where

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

badfive : Fin 5
badfive = mkFin 5
