{-# OPTIONS --sized-types #-}
-- feature: sort_system/special_sorts
-- expect: accept
-- With --sized-types, `Size` lives in the special sort `SizeUniv`.
module ch29_sort_system.ex14_size_universe where

open import Agda.Builtin.Size

size : SizeUniv
size = Size
