-- feature: module_system/reexporting_names
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex23_reject_unexported_opening where

-- A plain `open` inside `Prelude` is not exported, so `Prelude.true` does
-- not exist.

module Bool₁ where
  data Bool₁ : Set where
    true false : Bool₁

module Prelude where
  open Bool₁

yes : Bool₁.Bool₁
yes = Prelude.true
