-- feature: telescopes/telescope bindings
-- expect: reject
-- agda-error: Not in scope:
module ch06_telescopes.ex03_reject_binding_out_of_order where

-- A binding may only depend on the bindings to its left.

open import Agda.Builtin.Nat

postulate
  Vec : Set → Nat → Set
  length : (v : Vec A n) (A : Set) (n : Nat) → Nat
