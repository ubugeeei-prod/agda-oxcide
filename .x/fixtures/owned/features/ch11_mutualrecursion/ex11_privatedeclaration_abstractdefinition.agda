-- feature: mutualrecursion/forward declaration
-- expect: accept
-- note: adapted from the Agda user manual (mutual-recursion.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch11_mutualrecursion.ex11_privatedeclaration_abstractdefinition (A : Set) (e : A) where

-- For a separated declaration and definition, `private` goes on the
-- declaration and `abstract` on the definition.

private
  f : A

abstract
  f = e
