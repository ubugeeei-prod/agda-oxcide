-- feature: reflection/normalised_tc_terms
-- expect: reject
-- agda-error: expected a word64 constructor
module ch49_reflection.ex28_reject_word64_tc_shape where

-- Pinned Agda does not expose the normalised word under the reflected
-- word64 constructor. The checker must not let that pattern succeed.

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit
open import Agda.Builtin.Word

inspect : Term → Term → TC ⊤
inspect (lit (word64 _)) hole = unify hole (con (quote true) [])
inspect _ _ = typeError (strErr "expected a word64 constructor" ∷ [])

test : Bool
test = unquote λ h →
  bindTC (withNormalisation true (quoteTC (primWord64FromNat 5))) λ t →
  inspect t h
