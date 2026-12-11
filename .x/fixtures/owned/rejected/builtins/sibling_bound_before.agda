-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module sibling_bound_before where

-- Neither module imports the other, but a module checked later in the
-- session sees the builtins of those checked before it. Agda reports the
-- second binding of NATURAL where siblings.own_nat makes it.
import siblings.uses_nat
import siblings.own_nat
