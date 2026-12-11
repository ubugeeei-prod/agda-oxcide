-- Pinned Agda 2.8.0 rejects this module with [ExpectedBindingForParameter].
module declared_datatype_parameter_unbound where

-- The definition of a declared datatype must bind each of its parameters,
-- by a name or by `_`, even one that it does not use.

data L (A : Set) : Set

data L where
  nil : L _
