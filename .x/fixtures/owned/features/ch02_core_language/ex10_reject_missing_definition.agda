-- feature: core_language/signatures and definitions
-- expect: reject
-- agda-error: declared but not accompanied by a
module ch02_core_language.ex10_reject_missing_definition where

-- A signature must be completed by a definition in the same block.

open import Agda.Builtin.Nat

orphan : Nat
