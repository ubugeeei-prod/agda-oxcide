-- feature: built_ins/sorts
-- expect: reject
-- agda-error: Duplicate binding for built-in thing TYPE, previous binding to Set
module ch19_built_ins.ex30_reject_sort_rebinding where

-- The sort built-ins are declared once, in `Agda.Primitive`, and cannot be
-- bound again.

postulate Universe : Set₁

{-# BUILTIN TYPE Universe #-}
