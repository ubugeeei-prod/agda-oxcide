-- feature: built_ins/unit
-- expect: reject
-- agda-error: Builtin UNIT must be a singleton record type
module ch19_built_ins.ex02_reject_unit_datatype where

-- `UNIT` must be a record type; a one-constructor data type is rejected.

data ⊤ : Set where
  tt : ⊤

{-# BUILTIN UNIT ⊤ #-}
