-- feature: implicit_arguments/tactic arguments
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex18_tacticargument where

-- `@(tactic t)` solves an omitted implicit argument by running the
-- reflection tactic `t : Term → TC ⊤`.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

seventeen : Term → TC ⊤
seventeen hole = unify hole (lit (nat 17))

chosen : {@(tactic seventeen) n : Nat} → Nat
chosen {n} = n

check : chosen ≡ 17
check = refl

overridden : chosen {3} ≡ 3
overridden = refl
