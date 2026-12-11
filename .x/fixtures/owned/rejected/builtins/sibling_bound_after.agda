-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module sibling_bound_after where

-- The same modules in the other order. Agda reports the binding where
-- siblings.uses_nat imports Agda.Builtin.Nat.
import siblings.own_nat
import siblings.uses_nat
