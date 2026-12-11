-- feature: core_language/declarations
-- expect: accept
module ch02_core_language.ex01_declaration_kinds where

-- A program is a sequence of declarations. Each one introduces a name
-- with a type and a definition: a data type, a record, and a function.

data Colour : Set where
  red green : Colour

record Point : Set where
  field
    x y : Colour

swap : Point → Point
swap p = record { x = Point.y p ; y = Point.x p }
