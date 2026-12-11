{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_modules
-- expect: accept
-- Marking a module `@0` erases every definition inside it.
-- note: adapted from the Agda user manual (runtime-irrelevance), MIT license
module ch35_runtime_irrelevance.ex14_erased_modules where

module @0 _ where
  F : @0 Set → Set
  F A = A

module M (@0 A : Set) where
  record R : Set where
    field
      @0 x : A

module @0 N (@0 A : Set) = M A
