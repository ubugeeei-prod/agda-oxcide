{-# OPTIONS --safe #-}
-- feature: foreign-function-interface/safe
-- expect: accept
module ch50_foreign_function_interface.ex15_foreign_under_safe where

-- A FOREIGN pragma only adds backend code, and --safe allows it.

{-# FOREIGN GHC import Data.Maybe #-}
