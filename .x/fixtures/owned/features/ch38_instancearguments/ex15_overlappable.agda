-- feature: instance_arguments/overlap
-- expect: accept
-- Marking the general instance OVERLAPPABLE lets the strictly more
-- specific `pretty-list` win.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex15_overlappable where

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.String

record Show (A : Set) : Set where
  field show : A → String
open Show ⦃ ... ⦄

record Pretty (A : Set) : Set where
  field pretty : A → String
open Pretty ⦃ ... ⦄

instance
  pretty-show : ∀ {a} ⦃ _ : Show a ⦄ → Pretty a
  pretty-show = record { pretty = show }

postulate instance
  show-nat    : Show Nat
  pretty-list : ∀ {a} ⦃ _ : Pretty a ⦄ → Pretty (List a)

{-# OVERLAPPABLE pretty-show #-}

_ : String
_ = pretty (1 ∷ 2 ∷ 3 ∷ [])
