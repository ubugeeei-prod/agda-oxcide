-- feature: telescopes/omitted binding types
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex05_untyped_parameters where

-- Data, record, and module parameters may omit their types, which are
-- then inferred as if written `_`.

open import Agda.Builtin.Nat

postulate
  Vec : Set → Nat → Set

data D A n (v : Vec A n) : Set where
  d : A → D A n v

record R A n (v : Vec A n) : Set where
  field r : A

module M A n (v : Vec A n) where
  first : D A n v → A
  first (d a) = a
