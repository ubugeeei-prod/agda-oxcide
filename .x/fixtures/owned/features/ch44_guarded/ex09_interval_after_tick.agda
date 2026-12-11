{-# OPTIONS --cubical --guarded #-}
-- feature: guarded/cubical
-- expect: accept
module ch44_guarded.ex09_interval_after_tick where

-- Interval variables are the exception to the tick rule: `p i` may be
-- applied to `α` even though `i` was bound after `α`.

open import Agda.Primitive.Cubical using (I)
open import ch44_guarded.ex08_later_extensionality

swap : {A : Set} → (I → ▹ A) → ▹ (I → A)
swap p α i = p i α
