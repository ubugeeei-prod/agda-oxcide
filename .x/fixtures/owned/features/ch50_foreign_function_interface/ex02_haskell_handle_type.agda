-- feature: foreign-function-interface/compile-type
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex02_haskell_handle_type where

-- An opaque Haskell type is exposed as a postulated Agda type with the
-- `type` form of COMPILE.

{-# FOREIGN GHC import qualified System.IO #-}

postulate
  FileHandle : Set

{-# COMPILE GHC FileHandle = type System.IO.Handle #-}
