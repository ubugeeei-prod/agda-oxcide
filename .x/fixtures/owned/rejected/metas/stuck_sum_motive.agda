-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module stuck_sum_motive where

-- The motive λ x → Q x _ leaves an unknown applied to n + d. Agda binds
-- _+_ as a primitive, so that argument may still be matched on: the
-- unknown is outside the pattern fragment and cannot be pruned. Pinned
-- Agda 2.8.0 reports the unknown and its two constraints as unsolved;
-- the constant solution t is not the only one.

open import Agda.Builtin.Nat using (Nat; _+_)
open import Agda.Builtin.Equality using (_≡_; refl)

subst : (P : Nat → Set) {x y : Nat} → x ≡ y → P x → P y
subst P refl p = p

swap : (n d t : Nat) → n + d ≡ d + n → (Q : Nat → Nat → Set) →
       Q (n + d) t → Q (d + n) t
swap n d t e Q q = subst (λ x → Q x _) e q
