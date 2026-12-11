-- feature: abstract_definitions/scope_of_abstraction
-- expect: accept
module ch20_abstractdefinitions.ex14_anonymous_modules_share_scope where

-- Anonymous modules share abstract scope with their parent, so the parent
-- can see inside their abstract definitions.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module _ where
  abstract
    y : Nat
    y = 0

abstract
  y-is-0 : y ≡ 0
  y-is-0 = refl
