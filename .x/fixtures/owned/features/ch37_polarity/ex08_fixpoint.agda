{-# OPTIONS --polarity #-}
-- feature: polarity/positivity_checking
-- expect: accept
-- The fixpoint of any strictly positive type former is definable: the
-- positivity checker trusts the `@++` annotation on `F`.
-- note: adapted from the Agda user manual (polarity), MIT license
module ch37_polarity.ex08_fixpoint where

open import Agda.Builtin.Nat

data Mu (F : @++ Set → Set) : Set where
  fix : F (Mu F) → Mu F

ListF : @++ Set → Set
ListF A = Nat → A

Tree : Set
Tree = Mu ListF
