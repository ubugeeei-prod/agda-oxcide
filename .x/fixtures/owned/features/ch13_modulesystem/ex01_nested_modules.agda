-- feature: module_system/basics
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex01_nested_modules where

-- Modules nest by indentation. Inside `B`, names of the enclosing module
-- (such as `Nat` and `suc`) are used without qualification.

open import Agda.Builtin.Nat

module B where
  f : Nat → Nat
  f n = suc n

g : Nat → Nat → Nat
g n m = m
