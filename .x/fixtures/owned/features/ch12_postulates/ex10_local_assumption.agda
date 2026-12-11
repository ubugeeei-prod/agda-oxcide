-- feature: postulates/local uses of postulate
-- expect: accept
-- note: adapted from the Agda user manual (postulates.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch12_postulates.ex10_local_assumption where

-- Postulates are declarations, so they can appear wherever declarations
-- are allowed, for example in a where-block. Its type may be `_`.

my-theorem : (A : Set) → A
my-theorem A = I-prove-this-later
  where
    postulate I-prove-this-later : _
