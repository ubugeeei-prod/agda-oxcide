{-# OPTIONS --no-import-sorts #-}
-- feature: built_ins/sorts
-- expect: reject
-- agda-error: Not in scope
module ch19_built_ins.ex32_reject_unimported_set where

-- Without the implicit import, `Set` is not in scope.

postulate A : Set
