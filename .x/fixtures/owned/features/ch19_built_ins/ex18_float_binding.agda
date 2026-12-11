-- feature: built_ins/floats
-- expect: accept
module ch19_built_ins.ex18_float_binding where

-- Binding `FLOAT` to a postulate enables float literals; float primitives
-- can then be declared with matching types.

postulate Float : Set
{-# BUILTIN FLOAT Float #-}

primitive
  primFloatTimes  : Float → Float → Float
  primFloatNegate : Float → Float

half : Float
half = 0.5

minusHalf : Float
minusHalf = primFloatNegate (primFloatTimes half 1.0)
