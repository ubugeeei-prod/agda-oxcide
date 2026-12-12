-- feature: syntactic_sugar/do_notation/desugaring
-- expect: reject
-- agda-error: should be empty
module ch16_syntactic_sugar.ex23_reject_inhabited_absurd_bind where

-- Finishing a block with an absurd bind is allowed only if the bound
-- type has no inhabitant.

open import Agda.Builtin.Nat

_>>=_ : {A B : Set} → A → (A → B) → B
x >>= k = k x

bad : Nat → Nat
bad n = do
  () ← n
