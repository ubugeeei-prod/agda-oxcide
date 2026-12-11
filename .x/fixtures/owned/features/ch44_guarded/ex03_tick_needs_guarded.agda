-- feature: guarded/option
-- expect: reject
-- agda-error: Lock attributes have not been enabled (use --guarded to enable
module ch44_guarded.ex03_tick_needs_guarded where

-- Tick-annotated binders are available only with --guarded.

primitive
  primLockUniv : Set₁

postulate
  Tick : primLockUniv

▹_ : Set → Set
▹ A = (@tick α : Tick) → A
