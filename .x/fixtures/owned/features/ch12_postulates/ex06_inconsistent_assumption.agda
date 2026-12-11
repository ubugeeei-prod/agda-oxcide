-- feature: postulates/consistency
-- expect: accept
-- note: The case is accepted on purpose: it shows why postulates are risky.
-- note: adapted from the Agda user manual (postulates.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch12_postulates.ex06_inconsistent_assumption where

-- Nothing stops a postulate from inhabiting the empty type, after which
-- every type is inhabited.

data False : Set where

postulate bottom : False

anything : (A : Set) → A
anything A with bottom
... | ()
