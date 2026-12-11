-- feature: postulates/general form
-- expect: accept
-- note: adapted from the Agda user manual (postulates.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch12_postulates.ex01_postulated_names where

-- A postulate block declares names with types but no definitions. Several
-- names may share one type.

postulate
  A B    : Set
  a      : A
  b      : B
  _=AB=_ : A → B → Set
  a==b   : a =AB= b
