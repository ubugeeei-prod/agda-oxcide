-- feature: instance_arguments/overlap
-- expect: reject
-- agda-error: [UnsolvedConstraints]
-- By default, overlapping candidates are an error: `pretty-show` and
-- `pretty-list` both apply to `Pretty (List Nat)`.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex14_overlapping_rejected where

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

_ : String
_ = pretty (1 ∷ 2 ∷ 3 ∷ [])
