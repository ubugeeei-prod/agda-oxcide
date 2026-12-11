-- feature: reflection/unquoting-declarations
-- expect: accept
module ch49_reflection.ex13_generated_datatype where

-- `unquoteDecl data` declares a datatype and its constructors with
-- `declareData` and `defineData`.

open import Agda.Builtin.List
open import Agda.Builtin.Reflection
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit

set₀ : Term
set₀ = agda-sort (lit 0)

makeSwitch : Name → Name → Name → TC ⊤
makeSwitch d on off =
  bindTC (declareData d 0 set₀) λ _ →
  defineData d ((on , quantity-ω , def d []) ∷ (off , quantity-ω , def d []) ∷ [])

unquoteDecl data Switch constructor on off = makeSwitch Switch on off

toggle : Switch → Switch
toggle on  = off
toggle off = on
