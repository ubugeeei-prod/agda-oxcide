-- feature: lexical_structure/literals/integers
-- expect: reject
-- agda-error: No binding for builtin thing FROMNEG
module ch01_lexical_structure.ex11_reject_negative_literal_without_overloading where

-- Negative integer literals have no default interpretation; without a
-- `FROMNEG` binding, `-42` cannot be given any type.

open import Agda.Builtin.Nat

minus : Nat
minus = -42
