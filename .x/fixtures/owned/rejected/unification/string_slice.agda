-- Pinned Agda 2.8.0 rejects this module with [ShouldBeEmpty].

{-# OPTIONS --safe #-}

module string_slice where

open import Agda.Builtin.Char
open import Agda.Builtin.String
open import Agda.Builtin.Maybe
open import Agda.Builtin.Sigma
open import Agda.Builtin.Equality

data ⊥ : Set where

rest : Maybe (Σ Char (λ _ → String)) → String
rest nothing = ""
rest (just (_ , tail)) = tail

data D : String → Set where
  d : D "bc"

-- The tail of "abc" is the string "bc", even when it is kept as a slice
-- of the longer string. The constructor d applies, so this is not absurd.
bad : D (rest (primStringUncons "abc")) → ⊥
bad ()

absurd : ⊥
absurd = bad d
