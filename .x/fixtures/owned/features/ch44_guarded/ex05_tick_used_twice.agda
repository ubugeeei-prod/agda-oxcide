{-# OPTIONS --guarded #-}
-- feature: guarded/tick-application
-- expect: reject
-- agda-error: The lock variable α can not appear simultaneously in the "later"
module ch44_guarded.ex05_tick_used_twice where

-- One tick cannot be spent twice. Joining ▹ ▹ A into ▹ A would collapse
-- two steps of guarded recursion into one, which is unsound.

open import ch44_guarded.ex01_later_modality

join : {A : Set} → ▹ ▹ A → ▹ A
join x α = x α α
