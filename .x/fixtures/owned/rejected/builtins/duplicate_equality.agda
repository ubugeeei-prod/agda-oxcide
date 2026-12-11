-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module duplicate_equality where

open import Agda.Builtin.Equality

data _≣_ {a} {A : Set a} (x : A) : A → Set a where
  same : x ≣ x

{-# BUILTIN EQUALITY _≣_ #-}
