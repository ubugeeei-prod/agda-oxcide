{-# OPTIONS --cubical --guarded #-}
-- feature: guarded/cubical
-- expect: reject
-- agda-error: The variable n can not be mentioned here, since it was not
module ch44_guarded.ex10_ordinary_after_tick where

-- The interval exception does not extend to ordinary variables bound
-- after the tick.

open import Agda.Builtin.Nat
open import ch44_guarded.ex08_later_extensionality

swap : {A : Set} → (Nat → ▹ A) → ▹ (Nat → A)
swap p α n = p n α
