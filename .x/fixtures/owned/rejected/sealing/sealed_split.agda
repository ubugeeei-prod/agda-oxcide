-- Pinned Agda 2.8.0 rejects this module with [NoParseForLHS].

module sealed_split where

open import Agda.Builtin.Nat
open import seals.sealed

-- Nor can an importer match on them.
unbox : Box → Nat
unbox (box n) = n
