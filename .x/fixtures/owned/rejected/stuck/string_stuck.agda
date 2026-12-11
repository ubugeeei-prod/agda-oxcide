-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module string_stuck where

open import Agda.Builtin.String
open import Agda.Builtin.Equality

left : (s : String) → primStringAppend "" s ≡ s
left s = refl
