-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module majority where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

majority : Bool → Bool → Bool → Bool
majority true  true  true  = true
majority x     true  false = x
majority false y     true  = y
majority true  false z     = z
majority false false false = false

stuck : (x : Bool) → majority x true false ≡ x
stuck x = refl
