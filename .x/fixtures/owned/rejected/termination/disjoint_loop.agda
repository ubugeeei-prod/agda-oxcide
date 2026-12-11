-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module disjoint_loop where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

disjoint : zero ≡ suc zero → ⊥
disjoint p = disjoint p
