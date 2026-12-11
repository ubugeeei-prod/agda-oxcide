-- feature: recordtypes/inductive records
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex27_finite_depth_tree where

-- An `inductive` record may mention itself in its fields. It keeps
-- η-equality, so it can be matched on and recursed over.

open import Agda.Builtin.Equality
open import Agda.Builtin.List

record Tree (A : Set) : Set where
  inductive
  constructor tree
  field
    elem     : A
    subtrees : List (Tree A)
open Tree

eta-Tree : {A : Set} (t : Tree A) → t ≡ tree (elem t) (subtrees t)
eta-Tree t = refl

map-Tree : {A B : Set} → (A → B) → Tree A → Tree B
map-Tree {A} {B} f (tree x ts) = tree (f x) (map-subtrees ts)
  where
    map-subtrees : List (Tree A) → List (Tree B)
    map-subtrees []       = []
    map-subtrees (t ∷ ts) = map-Tree f t ∷ map-subtrees ts
