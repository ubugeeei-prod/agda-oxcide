-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module pair_component_family where

-- A pair of variables can be inverted through its projections, but the
-- first field here is suc x. A solution can still match on it, so pinned
-- Agda 2.8.0 leaves F unsolved.

open import Agda.Builtin.Nat using (Nat; suc)
open import Agda.Builtin.Sigma using (Σ; _,_)

Pair : Set
Pair = Σ Nat (λ _ → Nat)

family : (F : Pair → Set) → ((x y : Nat) → F (suc x , y)) → Set
family F g = Nat

add : Nat → Nat → Nat
add x y = y

open-family : Set
open-family = family _ add
