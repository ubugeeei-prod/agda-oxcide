-- feature: irrelevance/irrelevant_declarations
-- expect: accept
-- Functions and postulates declared with a dot are irrelevant; they may be
-- used as arguments in irrelevant positions.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex10_irrelevant_definitions where

open import Agda.Builtin.Nat

.irrFunction : Nat → Nat
irrFunction zero    = zero
irrFunction (suc n) = suc (suc (irrFunction n))

postulate
  .assume-false : (A : Set) → A
  .irrAx        : ∀ {ℓ} {A : Set ℓ} → .A → A

const : Nat → .Nat → Nat
const n _ = n

five : Nat
five = const 5 (irrFunction 3)

six : Nat
six = const 6 (assume-false Nat)
