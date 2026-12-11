-- feature: core_language/internal syntax
-- expect: reject
-- agda-error: Bool !=< Nat
module ch02_core_language.ex18_reject_type_mismatch where

-- Type checking produces internal syntax only for well-typed terms.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

wrong : Nat
wrong = true
