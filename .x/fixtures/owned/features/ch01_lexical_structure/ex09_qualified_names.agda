-- feature: lexical_structure/names
-- expect: accept
module ch01_lexical_structure.ex09_qualified_names where

-- A qualified name is a dot-separated sequence of names, used to refer to
-- definitions inside other modules.

module Outer where
  module Inner where
    data Unit : Set where
      unit : Unit

value : Outer.Inner.Unit
value = Outer.Inner.unit

viaDatatypeModule : Outer.Inner.Unit
viaDatatypeModule = Outer.Inner.Unit.unit
