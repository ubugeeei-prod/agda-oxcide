-- feature: recordtypes/instance fields
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex39_omitted_instancefield_clauses where

-- Copattern definitions of instances may omit clauses for instance
-- fields; instance search fills them in.

open import Agda.Builtin.Bool
import Agda.Builtin.Nat as N
open N using (Nat)

record Eq (A : Set) : Set where
  field
    _==_ : A → A → Bool
open Eq {{...}}

record Ord (A : Set) : Set where
  field
    _<_ : A → A → Bool
    overlap {{eqA}} : Eq A
open Ord {{...}} hiding (eqA)

instance
  EqNat : Eq Nat
  _==_ {{EqNat}} = N._==_

  OrdNat : Ord Nat
  _<_ {{OrdNat}} = N._<_
