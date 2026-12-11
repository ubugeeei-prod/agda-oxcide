-- Pinned Agda 2.8.0 rejects this module with [NotInScope].
module declared_fields_parameter_out_of_scope where

-- The definition of a declared record binds only the parameters that its
-- own header names. Here it names none, so `A` is not in scope.

record R (A : Set) : Set

record R where
  field x : A
