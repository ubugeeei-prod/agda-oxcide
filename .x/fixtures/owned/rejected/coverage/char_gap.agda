-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module char_gap where

open import Agda.Builtin.Char
open import Agda.Builtin.Bool

vowel : Char → Bool
vowel 'a' = true
vowel 'e' = true
