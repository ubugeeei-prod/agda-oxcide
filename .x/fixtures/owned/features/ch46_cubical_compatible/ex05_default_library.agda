-- feature: cubical-compatible/import
-- expect: accept
module ch46_cubical_compatible.ex05_default_library where

-- A module with Agda's default options, which include K.

data Shape : Set where
  circle square : Shape
