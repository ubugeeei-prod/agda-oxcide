-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module conjunction_split where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

both : Bool → Bool → Bool
both true  y = y
both false _ = false

stuck : (x : Bool) → both x false ≡ false
stuck x = refl
