-- feature: implicit_arguments/underscores
-- expect: reject
-- agda-error: Unsolved metas at the following locations:
module ch05_implicit_arguments.ex02_reject_unsolvable_underscore where

-- If nothing determines the value of `_`, Agda reports an error.

open import Agda.Builtin.Nat

ignore : Set → Nat
ignore _ = 0

zero′ : Nat
zero′ = ignore _
