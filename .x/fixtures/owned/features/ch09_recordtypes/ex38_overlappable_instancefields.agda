-- feature: recordtypes/instance fields
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex38_overlappable_instancefields where

-- Marking both fields `overlap` lets instance search pick the left-most
-- candidate, here the one from `Ord`.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat using (Nat)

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
    overlap {{eqA}} : Eq A
open Ord {{...}} hiding (eqA)

record Num (A : Set) : Set where
  field
    fromNat : Nat → A
    overlap {{eqA}} : Eq A
open Num {{...}} hiding (eqA)

_≤3 : {A : Set} {{OrdA : Ord A}} {{NumA : Num A}} → A → Bool
x ≤3 = (x == fromNat 3) || (x < fromNat 3)
