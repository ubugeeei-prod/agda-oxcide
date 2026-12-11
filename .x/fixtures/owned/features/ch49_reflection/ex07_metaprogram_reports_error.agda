-- feature: reflection/type-errors
-- expect: reject
-- agda-error: refused to fill a hole of Nat
module ch49_reflection.ex07_metaprogram_reports_error where

-- `typeError` aborts a metaprogram with a message built from error parts,
-- which may embed names and terms.

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

macro
  refuse : Term → TC ⊤
  refuse hole = typeError (strErr "refused to fill a hole of " ∷ nameErr (quote Nat) ∷ [])

answer : Nat
answer = refuse
