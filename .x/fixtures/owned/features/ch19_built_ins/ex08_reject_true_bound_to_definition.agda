-- feature: built_ins/booleans
-- expect: reject
-- agda-error: yes must be a constructor in the binding to builtin TRUE
module ch19_built_ins.ex08_reject_true_bound_to_definition where

-- `TRUE` must name a constructor of the `BOOL` type, not a definition.

data Bool : Set where
  true false : Bool

{-# BUILTIN BOOL Bool #-}

yes : Bool
yes = true

{-# BUILTIN TRUE yes #-}
