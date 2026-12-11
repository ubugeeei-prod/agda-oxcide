-- Pinned Agda 2.8.0 rejects this module with [NotInScope].
module declared_datatype_parameter_out_of_scope where

-- The definition of a declared datatype binds only the parameters that its
-- own header names. Here it names none, so `A` is not in scope.

data L (A : Set) : Set

data L where
  nil : L A
