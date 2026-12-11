-- Pinned Agda 2.8.0 rejects this module with [SplitOnIrrelevant].

module irrelevant_match where

open import Agda.Builtin.Bool

choose : .Bool → Bool
choose true  = false
choose false = true
