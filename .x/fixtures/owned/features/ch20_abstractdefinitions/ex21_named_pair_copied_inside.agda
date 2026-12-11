-- feature: abstract_definitions/scope
-- expect: accept
module ch20_abstractdefinitions.ex21_named_pair_copied_inside where

-- An abstract definition in the module around the record's module can copy
-- it: a named constructor counts as declared there. Abstract data keeps its
-- constructors out of the copy altogether.

module Inner where
  abstract
    record Pair : Set₁ where
      constructor pair
      field
        fst : Set

    data Box : Set₁ where
      box : Set → Box

module Boxes = Inner using (Box)

abstract
  f : Set₁
  f = Set
    where
      module M = Inner
