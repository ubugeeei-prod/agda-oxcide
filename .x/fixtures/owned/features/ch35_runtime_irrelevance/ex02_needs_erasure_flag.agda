-- feature: runtime_irrelevance/syntax
-- expect: reject
-- agda-error: [AttributeKindNotEnabled]
-- The `@0` annotation is only accepted with the --erasure option.
module ch35_runtime_irrelevance.ex02_needs_erasure_flag where

open import Agda.Builtin.Nat

const : Nat → @0 Nat → Nat
const n _ = n
