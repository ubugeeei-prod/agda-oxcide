{-# OPTIONS --guarded #-}
-- feature: guarded/tick-application
-- expect: reject
-- agda-error: The lock variable α can not appear simultaneously in the "later"
module ch44_guarded.ex07_tick_on_both_sides where

-- A tick may appear in the argument of a tick application, but then not
-- in the function being applied.

open import ch44_guarded.ex01_later_modality

postulate
  Other : primLockUniv
  relabel : Other → Tick
  pairs : (@tick α β : Tick) → Set

both : (@tick α : Other) → Set
both α = pairs (relabel α) (relabel α)
