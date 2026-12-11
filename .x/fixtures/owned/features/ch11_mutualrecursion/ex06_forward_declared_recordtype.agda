-- feature: mutualrecursion/forward declaration
-- expect: accept
-- note: adapted from the Agda user manual (mutual-recursion.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch11_mutualrecursion.ex06_forward_declared_recordtype where

-- Records are split the same way: the declaration has the telescope and
-- sort, the definition only names the parameters.

record Sigma (A : Set) (B : A → Set) : Set

record Sigma A B where
  constructor _,_
  field fst : A
        snd : B fst
