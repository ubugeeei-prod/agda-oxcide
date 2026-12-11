-- Pinned Agda 2.8.0 rejects this module with [InvalidBuiltin].

module always_equality where

-- The constructor relates every pair, so this is no equality. Rewriting
-- with it must never be reached.
open import Agda.Builtin.Bool

data Always {A : Set} (x : A) : A → Set where
  always : (y : A) → Always x y

{-# BUILTIN EQUALITY Always #-}

f : Bool → Bool
f x rewrite always {x = false} true = x
