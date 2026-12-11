{-# OPTIONS --flat-split #-}
-- feature: flat/flat-split
-- expect: accept
module ch48_flat.ex11_flat_split_implies_cohesion where

-- --flat-split turns on --cohesion as well, so this module needs no
-- second flag.

open import Agda.Builtin.Bool

crispNot : (@♭ b : Bool) → Bool
crispNot true  = false
crispNot false = true
