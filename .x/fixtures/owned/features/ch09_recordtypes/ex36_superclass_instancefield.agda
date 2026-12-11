-- feature: recordtypes/instance fields
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex36_superclass_instancefield where

-- An instance field models a superclass: an `Ord A` argument also makes
-- its `Eq A` field available to instance search.

open import Agda.Builtin.Bool

_||_ : Bool → Bool → Bool
true  || x = true
false || x = x

record Eq (A : Set) : Set where
  field
    _==_ : A → A → Bool
open Eq {{...}}

record Ord (A : Set) : Set where
  field
    _<_ : A → A → Bool
    {{eqA}} : Eq A
open Ord {{...}} hiding (eqA)

_≤_ : {A : Set} {{OrdA : Ord A}} → A → A → Bool
x ≤ y = (x == y) || (x < y)
