-- feature: core_language/declarations
-- expect: accept
module ch02_core_language.ex02_modules_and_postulates where

-- Modules and postulates are declarations too. A module groups
-- declarations under a qualified name; a postulate declares a name
-- with a type but no definition.

postulate
  Atom : Set
  hydrogen : Atom

module Chemistry where
  pair : Atom → Atom → Atom
  pair a _ = a

h₂ : Atom
h₂ = Chemistry.pair hydrogen hydrogen
