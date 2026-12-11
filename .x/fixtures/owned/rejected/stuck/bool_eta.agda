-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module bool_eta where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

not : Bool → Bool
not true  = false
not false = true

stuck : (b : Bool) → not (not b) ≡ b
stuck b = refl
