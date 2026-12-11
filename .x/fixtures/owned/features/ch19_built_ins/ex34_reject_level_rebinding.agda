-- feature: built_ins/universe_levels
-- expect: reject
-- agda-error: Duplicate binding for built-in thing LEVEL, previous binding to
module ch19_built_ins.ex34_reject_level_rebinding where

-- `Agda.Primitive` is auto-imported, so the level built-ins cannot be
-- changed.

postulate MyLevel : Set

{-# BUILTIN LEVEL MyLevel #-}
