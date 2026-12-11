-- feature: core_language/nice concrete syntax
-- expect: reject
-- agda-error: Multiple definitions of twice
module ch02_core_language.ex16_reject_duplicate_definition where

-- The nicifier assembles each definition from its parts and rejects a
-- name that is declared twice.

open import Agda.Builtin.Nat

twice : Nat
twice = 1

twice : Nat
twice = 2
