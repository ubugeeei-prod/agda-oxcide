-- Pinned Agda 2.8.0 rejects this module with [DefinitionIsErased].
{-# OPTIONS --erasure #-}
module erased_alias where

open import Agda.Builtin.Nat

module Original where
  value : Nat
  value = 7

@0 Erased : Set
Erased = Nat
  module Erased where
    module Alias = Original

bad : Nat
bad = Erased.Alias.value
