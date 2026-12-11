-- feature: lexical_structure/layout
-- expect: accept
-- note: adapted from the Agda user manual (lexical-structure), MIT license
module ch01_lexical_structure.ex22_layout_blocks where

-- The first token after a layout keyword fixes the block's column; deeper
-- lines continue a statement and shallower lines leave the block.

data Nat : Set where -- starts a layout block
    -- comments are not tokens
  zero : Nat      -- statement 1
  suc  : Nat →    -- statement 2
         Nat      -- also statement 2

one : Nat -- outside the layout block
one = suc zero

-- The indentation of the layout keyword itself does not matter.
two : Nat
two = suc one
       where
  unused : Nat
  unused = zero
