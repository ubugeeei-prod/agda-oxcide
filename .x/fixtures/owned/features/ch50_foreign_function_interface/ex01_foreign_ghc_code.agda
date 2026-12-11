-- feature: foreign-function-interface/foreign-pragma
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex01_foreign_ghc_code where

-- A FOREIGN pragma attaches backend code to the current module. The type
-- checker stores the text, and the GHC backend copies it into the output.

{-# FOREIGN GHC import Data.Maybe #-}

{-# FOREIGN GHC
  data Beads = End | Bead Beads

  countBeads :: Beads -> Integer
  countBeads End      = 0
  countBeads (Bead b) = 1 + countBeads b
#-}
