{-# OPTIONS --no-import-sorts #-}
-- feature: built_ins/sorts
-- expect: accept
module ch19_built_ins.ex31_unimported_sorts where

-- With `--no-import-sorts`, `Set` is not imported implicitly; it can be
-- imported explicitly, here under another name.

open import Agda.Primitive using () renaming (Set to Type)

postulate A : Type
