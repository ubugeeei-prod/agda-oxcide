-- feature: built_ins/io
-- expect: reject
-- agda-error: Set !=< Set → Set
module ch19_built_ins.ex38_reject_io_wrong_kind where

-- `IO` must be a type former `Set → Set`.

postulate IO : Set
{-# BUILTIN IO IO #-}
