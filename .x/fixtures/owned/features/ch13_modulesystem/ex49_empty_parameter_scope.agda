-- feature: module_system/parameterised_modules
-- expect: accept
module ch13_modulesystem.ex49_empty_parameter_scope where

-- A module signature can be applied, partially applied, or renamed even
-- if the module contains no public definitions.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

module Empty (A : Set) (x : A) where

module Numbers = Empty Nat using ()
module Applied = Numbers 2
module Same = Numbers
open Same 4

module Labeled (b : Bool) = Empty
module LabeledNat = Labeled true Nat 5

module Independent (b : Bool) where

module Parent (A : Set) where
  module Child (x : A) where
  module Forward = Independent

module WithNat = Parent Nat
open WithNat.Child 3
open WithNat.Forward true
