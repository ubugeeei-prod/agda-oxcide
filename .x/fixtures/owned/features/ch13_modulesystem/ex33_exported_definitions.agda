-- feature: module_system/splitting_programs_over_files
-- expect: accept
module ch13_modulesystem.ex33_exported_definitions where

-- A file-level module imported by the following cases. Its top-level name
-- matches its path: `ch13_modulesystem/ex33_exported_definitions.agda`.

open import Agda.Builtin.Nat

answer : Nat
answer = 42

double : Nat → Nat
double n = n + n

private
  secret : Nat
  secret = 0
