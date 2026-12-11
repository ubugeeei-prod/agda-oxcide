-- Pinned Agda 2.8.0 rejects this module with [ExpectedBindingForParameter].
module declared_fields_parameter_unbound where

-- The definition of a declared record must bind each of its parameters, by
-- a name or by `_`, even one that it does not use.

record R (A : Set) : Set

record R where
  field x : Set
