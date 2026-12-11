-- Pinned Agda 2.8.0 rejects this module with [SplitError.UnificationStuck].

{-# OPTIONS --without-K #-}

module string_without_k where

open import Agda.Builtin.String
open import Agda.Builtin.Equality

-- A string literal is not a constructor form. Deleting "a" = "a" needs K.
unique : (p : "a" ≡ "a") → p ≡ refl
unique refl = refl
