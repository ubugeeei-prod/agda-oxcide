{-# OPTIONS --cohesion #-}
-- feature: flat/flat-split
-- expect: reject
-- agda-error: Cannot pattern match against flat argument of type Bool
module ch48_flat.ex08_flat_match_without_split where

-- Without --flat-split, matching on a crisp argument is not allowed.

open import Agda.Builtin.Bool

crispNot : (@♭ b : Bool) → Bool
crispNot true  = false
crispNot false = true
