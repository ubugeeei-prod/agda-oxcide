-- feature: built_ins/characters
-- expect: reject
-- agda-error: The argument to BUILTIN CHAR must be a postulated name
module ch19_built_ins.ex20_reject_char_datatype where

-- `CHAR` must be bound to a postulated type, not to a data type.

data Char : Set where
  a b : Char

{-# BUILTIN CHAR Char #-}
