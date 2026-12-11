{-# OPTIONS --guarded #-}
-- feature: guarded/tick-application
-- expect: reject
-- agda-error: The variable later can not be mentioned here, since it was not
module ch44_guarded.ex06_bound_after_tick where

-- In `t α`, the function `t` must be typable in the context before the
-- tick `α`. A variable bound after `α` cannot be applied to it.

open import ch44_guarded.ex01_later_modality

extract : {A : Set} → @tick Tick → ▹ A → A
extract α later = later α
