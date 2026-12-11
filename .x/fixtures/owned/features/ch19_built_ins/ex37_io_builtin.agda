-- feature: built_ins/io
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex37_io_builtin where

-- Binding `IO` lets compilers check the type of `main`.

postulate IO : Set → Set
{-# BUILTIN IO IO #-}

record ⊤ : Set where

postulate main : IO ⊤
