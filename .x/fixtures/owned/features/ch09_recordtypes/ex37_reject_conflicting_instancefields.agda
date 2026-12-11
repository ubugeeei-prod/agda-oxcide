-- feature: recordtypes/instance fields
-- expect: reject
-- agda-error: Resolve instance argument
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex37_reject_conflicting_instancefields where

-- Two record arguments that both provide `Eq A` give two candidates, so
-- the `Eq A` goal of `_==_` is not resolved.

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
    {{eqA}} : Eq A
open Ord {{...}} hiding (eqA)

record Num (A : Set) : Set where
  field
    fromNat : Nat → A
    {{eqA}} : Eq A
open Num {{...}} hiding (eqA)

_≤3 : {A : Set} {{OrdA : Ord A}} {{NumA : Num A}} → A → Bool
x ≤3 = (x == fromNat 3) || (x < fromNat 3)
