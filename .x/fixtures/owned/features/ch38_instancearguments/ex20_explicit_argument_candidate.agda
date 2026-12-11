{-# OPTIONS --warning=error #-}
-- feature: instance_arguments/type_classes
-- expect: reject
-- agda-error: InstanceWithExplicitArg
-- An instance with an explicit argument can never be used, which Agda
-- reports (as a warning, made fatal by --warning=error).
module ch38_instancearguments.ex20_explicit_argument_candidate where

open import Agda.Builtin.Nat

record Default (A : Set) : Set where
  field default : A

instance
  const-default : Nat → Default Nat
  const-default n = record { default = n }
