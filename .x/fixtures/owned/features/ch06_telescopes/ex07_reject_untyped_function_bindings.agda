-- feature: telescopes/omitted binding types
-- expect: reject
-- agda-error: :<ERROR>
module ch06_telescopes.ex07_reject_untyped_function_bindings where

-- Without `∀`, bare names in a function type are read as expressions, not
-- as binders.

open import Agda.Builtin.Nat

postulate
  Vec : Set → Nat → Set
  f : A n (v : Vec A n) → Nat
